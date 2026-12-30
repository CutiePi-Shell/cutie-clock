#include "alarmmanager.h"

#include <QDataStream>
#include <QDebug>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>
#include <QUrl>
#include <QUuid>
#include <QtMath>

AlarmManager::AlarmManager(QObject *parent)
	: QObject(parent)
{
	// Generate a tiny built-in WAV tone so alarms ring out-of-the-box without external files.
	const QString tonePath = ensureAlarmToneFile();
	if (!tonePath.isEmpty()) {
		m_soundEffect.setSource(QUrl::fromLocalFile(tonePath));
		m_soundEffect.setLoopCount(QSoundEffect::Infinite);
		m_soundEffect.setVolume(0.9f);
	}

	loadAlarms();
	scheduleAllEnabledAlarms();

	// Check every second whether any enabled alarm has reached its trigger timestamp.
	m_checkTimer.setInterval(1000);
	connect(&m_checkTimer, &QTimer::timeout, this, &AlarmManager::checkAlarms);
	m_checkTimer.start();
}

void AlarmManager::addAlarm(int hour, int minute, const QString &label)
{
	const QString id = QUuid::createUuid().toString(QUuid::Id128).left(8);
	const QDateTime nextTrigger = computeNextTrigger(hour, minute);

	QVariantMap alarm;
	alarm[QStringLiteral("id")] = id;
	alarm[QStringLiteral("hour")] = hour;
	alarm[QStringLiteral("minute")] = minute;
	alarm[QStringLiteral("label")] = label.trimmed().isEmpty() ? tr("Alarm") : label.trimmed();
	alarm[QStringLiteral("enabled")] = true;
	alarm[QStringLiteral("triggerEpoch")] = nextTrigger.toSecsSinceEpoch();

	m_alarms.append(alarm);
	saveAlarms();

	// Schedule the systemd D-Bus wake-up 25 seconds before the alarm rings.
	m_wakeStatus = m_scheduler.scheduleWakeup(id, nextTrigger);
	emit wakeStatusChanged();
	emit alarmsChanged();
}

void AlarmManager::setAlarmEnabled(const QString &id, bool enabled)
{
	for (int i = 0; i < m_alarms.size(); ++i) {
		QVariantMap alarm = m_alarms[i].toMap();
		if (alarm[QStringLiteral("id")].toString() != id)
			continue;

		alarm[QStringLiteral("enabled")] = enabled;
		if (enabled) {
			const QDateTime nextTrigger = computeNextTrigger(
				alarm[QStringLiteral("hour")].toInt(),
				alarm[QStringLiteral("minute")].toInt());
			alarm[QStringLiteral("triggerEpoch")] = nextTrigger.toSecsSinceEpoch();
			m_wakeStatus = m_scheduler.scheduleWakeup(id, nextTrigger);
		} else {
			m_scheduler.cancelWakeup(id);
			m_wakeStatus = tr("Wake timer cancelled");
		}

		m_alarms[i] = alarm;
		saveAlarms();
		emit wakeStatusChanged();
		emit alarmsChanged();
		return;
	}
}

void AlarmManager::removeAlarm(const QString &id)
{
	for (int i = 0; i < m_alarms.size(); ++i) {
		if (m_alarms[i].toMap()[QStringLiteral("id")].toString() == id) {
			m_scheduler.cancelWakeup(id);
			m_alarms.removeAt(i);
			saveAlarms();
			emit alarmsChanged();
			return;
		}
	}
}

void AlarmManager::snooze(int minutes)
{
	const QString label = m_ringingLabel.isEmpty() ? tr("Snoozed Alarm") : m_ringingLabel;
	dismiss();

	const QDateTime snoozeTime = QDateTime::currentDateTime().addSecs(minutes * 60);
	addAlarm(snoozeTime.time().hour(), snoozeTime.time().minute(),
		tr("%1 (Snooze)").arg(label));
}

void AlarmManager::dismiss()
{
	stopSound();
	if (!m_ringing)
		return;
	m_ringing = false;
	m_ringingLabel.clear();
	m_ringingTime.clear();
	emit ringingChanged();
}

void AlarmManager::triggerAlert(const QString &title, const QString &timeText)
{
	m_ringing = true;
	m_ringingLabel = title;
	m_ringingTime = timeText;
	emit ringingChanged();

	startSound();
	m_scheduler.sendNotification(title, timeText);
}

void AlarmManager::checkAlarms()
{
	const qint64 nowEpoch = QDateTime::currentSecsSinceEpoch();
	bool changed = false;

	for (int i = 0; i < m_alarms.size(); ++i) {
		QVariantMap alarm = m_alarms[i].toMap();
		if (!alarm[QStringLiteral("enabled")].toBool())
			continue;

		const qint64 triggerEpoch = alarm[QStringLiteral("triggerEpoch")].toLongLong();
		if (triggerEpoch > 0 && nowEpoch >= triggerEpoch) {
			// Turn off this one-shot alarm so it does not keep firing every second.
			alarm[QStringLiteral("enabled")] = false;
			m_alarms[i] = alarm;
			changed = true;

			const QString timeStr = QStringLiteral("%1:%2")
				.arg(alarm[QStringLiteral("hour")].toInt(), 2, 10, QLatin1Char('0'))
				.arg(alarm[QStringLiteral("minute")].toInt(), 2, 10, QLatin1Char('0'));
			const QString label = alarm[QStringLiteral("label")].toString();

			triggerAlert(label, timeStr);
		}
	}

	if (changed) {
		saveAlarms();
		emit alarmsChanged();
	}
}

QDateTime AlarmManager::computeNextTrigger(int hour, int minute) const
{
	const QDateTime now = QDateTime::currentDateTime();
	QDateTime target(now.date(), QTime(hour, minute, 0));
	// If the chosen time already passed today, schedule it for tomorrow.
	if (target <= now)
		target = target.addDays(1);
	return target;
}

QString AlarmManager::storageFilePath() const
{
	const QString dirPath = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
	QDir().mkpath(dirPath);
	return dirPath + QStringLiteral("/alarms.json");
}

void AlarmManager::loadAlarms()
{
	QFile file(storageFilePath());
	if (!file.open(QIODevice::ReadOnly))
		return;

	const QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
	if (!doc.isArray())
		return;

	m_alarms.clear();
	for (const QJsonValue &val : doc.array()) {
		if (val.isObject())
			m_alarms.append(val.toObject().toVariantMap());
	}
}

void AlarmManager::saveAlarms() const
{
	QJsonArray array;
	for (const QVariant &item : m_alarms)
		array.append(QJsonObject::fromVariantMap(item.toMap()));

	QFile file(storageFilePath());
	if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
		qWarning() << "[AlarmManager] Could not save alarms to" << file.fileName();
		return;
	}
	file.write(QJsonDocument(array).toJson(QJsonDocument::Indented));
}

void AlarmManager::scheduleAllEnabledAlarms()
{
	const qint64 nowEpoch = QDateTime::currentSecsSinceEpoch();
	for (const QVariant &item : m_alarms) {
		const QVariantMap alarm = item.toMap();
		if (!alarm[QStringLiteral("enabled")].toBool())
			continue;

		const qint64 epoch = alarm[QStringLiteral("triggerEpoch")].toLongLong();
		if (epoch > nowEpoch) {
			m_wakeStatus = m_scheduler.scheduleWakeup(
				alarm[QStringLiteral("id")].toString(),
				QDateTime::fromSecsSinceEpoch(epoch));
		}
	}
}

void AlarmManager::startSound()
{
	if (m_soundEffect.source().isValid())
		m_soundEffect.play();
}

void AlarmManager::stopSound()
{
	if (m_soundEffect.isPlaying())
		m_soundEffect.stop();
}

// Generates a simple 1-second 880 Hz double-beep WAV file in AppDataLocation.
// This keeps the project self-contained without needing binary audio assets.
QString AlarmManager::ensureAlarmToneFile() const
{
	const QString dirPath = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
	QDir().mkpath(dirPath);
	const QString path = dirPath + QStringLiteral("/alarm-tone.wav");

	if (QFile::exists(path))
		return path;

	QFile file(path);
	if (!file.open(QIODevice::WriteOnly))
		return {};

	constexpr int sampleRate = 22050;
	constexpr int numSamples = sampleRate; // 1.0 second loop
	constexpr int dataBytes = numSamples * 2; // 16-bit mono PCM

	QDataStream out(&file);
	out.setByteOrder(QDataStream::LittleEndian);

	// Standard 44-byte WAV header
	file.write("RIFF", 4);
	out << static_cast<quint32>(36 + dataBytes);
	file.write("WAVE", 4);
	file.write("fmt ", 4);
	out << static_cast<quint32>(16);        // PCM chunk size
	out << static_cast<quint16>(1);         // PCM format
	out << static_cast<quint16>(1);         // 1 channel (mono)
	out << static_cast<quint32>(sampleRate);
	out << static_cast<quint32>(sampleRate * 2); // byte rate
	out << static_cast<quint16>(2);         // block align
	out << static_cast<quint16>(16);        // bits per sample
	file.write("data", 4);
	out << static_cast<quint32>(dataBytes);

	// Two crisp 880 Hz beeps per second (0.0-0.18s and 0.28-0.46s)
	constexpr double kTwoPi = 6.28318530717958647692;
	for (int i = 0; i < numSamples; ++i) {
		const double t = static_cast<double>(i) / sampleRate;
		const bool beepOn = (t < 0.18) || (t >= 0.28 && t < 0.46);
		const double sample = beepOn ? qSin(kTwoPi * 880.0 * t) * 0.6 : 0.0;
		out << static_cast<qint16>(sample * 32767.0);
	}

	return path;
}
