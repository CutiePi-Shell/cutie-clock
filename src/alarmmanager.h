#pragma once

#include <QDateTime>
#include <QObject>
#include <QString>
#include <QTimer>
#include <QUrl>
#include <QVariantList>

#include "alarmscheduler.h"

// AlarmManager is the C++ singleton exposed to QML as "AlarmManager".
//
// Responsibilities:
//   - Keep a list of alarms and save/load them as JSON in AppDataLocation.
//   - Ask AlarmScheduler to schedule/cancel a systemd D-Bus wake-up 25s early.
//   - Check every second if an alarm's target time has arrived, then ring!
//   - Generate a built-in alarm WAV tone (played by QML QtMultimedia) and send a D-Bus notification.
class AlarmManager : public QObject {
	Q_OBJECT

	Q_PROPERTY(QVariantList alarms READ alarms NOTIFY alarmsChanged)
	Q_PROPERTY(bool ringing READ ringing NOTIFY ringingChanged)
	Q_PROPERTY(QString ringingLabel READ ringingLabel NOTIFY ringingChanged)
	Q_PROPERTY(QString ringingTime READ ringingTime NOTIFY ringingChanged)
	Q_PROPERTY(QString wakeStatus READ wakeStatus NOTIFY wakeStatusChanged)
	Q_PROPERTY(int wakeLeadSeconds READ wakeLeadSeconds CONSTANT)
	Q_PROPERTY(QUrl alarmToneUrl READ alarmToneUrl CONSTANT)

public:
	explicit AlarmManager(QObject *parent = nullptr);

	QVariantList alarms() const { return m_alarms; }
	bool ringing() const { return m_ringing; }
	QString ringingLabel() const { return m_ringingLabel; }
	QString ringingTime() const { return m_ringingTime; }
	QString wakeStatus() const { return m_wakeStatus; }
	int wakeLeadSeconds() const { return AlarmScheduler::kWakeLeadSeconds; }
	QUrl alarmToneUrl() const { return m_alarmToneUrl; }

	// Called from QML to manage alarms.
	Q_INVOKABLE void addAlarm(int hour, int minute, const QString &label);
	Q_INVOKABLE void setAlarmEnabled(const QString &id, bool enabled);
	Q_INVOKABLE void removeAlarm(const QString &id);

	// Called from QML when the user taps Snooze or Dismiss on the ringing overlay.
	Q_INVOKABLE void snooze(int minutes = 5);
	Q_INVOKABLE void dismiss();

	// Also used by TimerPage when a countdown timer finishes.
	Q_INVOKABLE void triggerAlert(const QString &title, const QString &timeText);

signals:
	void alarmsChanged();
	void ringingChanged();
	void wakeStatusChanged();

private slots:
	void checkAlarms();

private:
	QDateTime computeNextTrigger(int hour, int minute) const;
	QString storageFilePath() const;
	QString ensureAlarmToneFile() const;
	void loadAlarms();
	void saveAlarms() const;
	void scheduleAllEnabledAlarms();

	AlarmScheduler m_scheduler;
	QTimer m_checkTimer;
	QUrl m_alarmToneUrl;

	QVariantList m_alarms;
	bool m_ringing = false;
	QString m_ringingLabel;
	QString m_ringingTime;
	QString m_wakeStatus;
};
