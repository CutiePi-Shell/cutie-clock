#include "alarmscheduler.h"

#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusMetaType>
#include <QDBusPendingCall>
#include <QDBusReply>
#include <QDBusVariant>
#include <QDebug>

// ── D-Bus custom types required by systemd's StartTransientUnit ──────────────
//
// systemd's StartTransientUnit has the D-Bus signature:
//   StartTransientUnit(s name, s mode, a(sv) properties, a(sa(sv)) aux)
//
// We define tiny structs so QtDBus can serialize them cleanly.

struct SystemdProperty {
	QString name;
	QDBusVariant value;
};
Q_DECLARE_METATYPE(SystemdProperty)

using SystemdPropertyList = QList<SystemdProperty>;
Q_DECLARE_METATYPE(SystemdPropertyList)

struct SystemdAuxUnit {
	QString name;
	SystemdPropertyList properties;
};
Q_DECLARE_METATYPE(SystemdAuxUnit)

using SystemdAuxUnitList = QList<SystemdAuxUnit>;
Q_DECLARE_METATYPE(SystemdAuxUnitList)

// ExecStart entry for a transient .service unit: (s path, as argv, b ignoreFailure)
struct SystemdExecCommand {
	QString path;
	QStringList argv;
	bool ignoreFailure = false;
};
Q_DECLARE_METATYPE(SystemdExecCommand)

using SystemdExecCommandList = QList<SystemdExecCommand>;
Q_DECLARE_METATYPE(SystemdExecCommandList)

static QDBusArgument &operator<<(QDBusArgument &arg, const SystemdProperty &prop)
{
	arg.beginStructure();
	arg << prop.name << prop.value;
	arg.endStructure();
	return arg;
}

static const QDBusArgument &operator>>(const QDBusArgument &arg, SystemdProperty &prop)
{
	arg.beginStructure();
	arg >> prop.name >> prop.value;
	arg.endStructure();
	return arg;
}

static QDBusArgument &operator<<(QDBusArgument &arg, const SystemdAuxUnit &unit)
{
	arg.beginStructure();
	arg << unit.name << unit.properties;
	arg.endStructure();
	return arg;
}

static const QDBusArgument &operator>>(const QDBusArgument &arg, SystemdAuxUnit &unit)
{
	arg.beginStructure();
	arg >> unit.name >> unit.properties;
	arg.endStructure();
	return arg;
}

static QDBusArgument &operator<<(QDBusArgument &arg, const SystemdExecCommand &cmd)
{
	arg.beginStructure();
	arg << cmd.path << cmd.argv << cmd.ignoreFailure;
	arg.endStructure();
	return arg;
}

static const QDBusArgument &operator>>(const QDBusArgument &arg, SystemdExecCommand &cmd)
{
	arg.beginStructure();
	arg >> cmd.path >> cmd.argv >> cmd.ignoreFailure;
	arg.endStructure();
	return arg;
}

static void registerSystemdMetaTypes()
{
	static bool registered = false;
	if (registered)
		return;
	registered = true;

	qDBusRegisterMetaType<SystemdProperty>();
	qDBusRegisterMetaType<SystemdPropertyList>();
	qDBusRegisterMetaType<SystemdAuxUnit>();
	qDBusRegisterMetaType<SystemdAuxUnitList>();
	qDBusRegisterMetaType<SystemdExecCommand>();
	qDBusRegisterMetaType<SystemdExecCommandList>();
}

// ── AlarmScheduler implementation ────────────────────────────────────────────

AlarmScheduler::AlarmScheduler(QObject *parent)
	: QObject(parent)
{
	registerSystemdMetaTypes();
}

QString AlarmScheduler::timerUnitName(const QString &alarmId)
{
	return QStringLiteral("cutie-clock-wake-%1.timer").arg(alarmId);
}

QString AlarmScheduler::serviceUnitName(const QString &alarmId)
{
	return QStringLiteral("cutie-clock-wake-%1.service").arg(alarmId);
}

QString AlarmScheduler::scheduleWakeup(const QString &alarmId, const QDateTime &alarmTime)
{
	// Step 1: Compute the early wake-up time (25 seconds before the alarm rings).
	QDateTime now = QDateTime::currentDateTime();
	QDateTime wakeTime = alarmTime.addSecs(-kWakeLeadSeconds);
	if (wakeTime <= now) {
		// If the alarm is less than 25s away, wake immediately (1s from now).
		wakeTime = now.addSecs(1);
	}

	QDBusConnection bus = QDBusConnection::systemBus();
	if (!bus.isConnected()) {
		qWarning() << "[AlarmScheduler] System D-Bus is not available; in-app timer will still run.";
		return QStringLiteral("D-Bus unavailable (in-app timer active)");
	}

	// Step 2: Build the transient .timer properties.
	// Using UTC for OnCalendar avoids daylight-saving ambiguity.
	const QString onCalendarSpec =
		wakeTime.toUTC().toString(QStringLiteral("yyyy-MM-dd HH:mm:ss")) + QStringLiteral(" UTC");

	SystemdPropertyList timerProps;
	timerProps.append({ QStringLiteral("Description"),
		QDBusVariant(QStringLiteral("Cutie Clock early wake-up for alarm %1").arg(alarmId)) });
	timerProps.append({ QStringLiteral("OnCalendar"), QDBusVariant(onCalendarSpec) });
	timerProps.append({ QStringLiteral("WakeSystem"), QDBusVariant(true) });
	// 1 second accuracy (in microseconds) so systemd does not delay the wake-up.
	timerProps.append({ QStringLiteral("AccuracyUSec"), QDBusVariant(qulonglong(1000000ULL)) });
	timerProps.append({ QStringLiteral("RemainAfterElapse"), QDBusVariant(false) });
	timerProps.append({ QStringLiteral("Unit"), QDBusVariant(serviceUnitName(alarmId)) });

	// Step 3: Provide a tiny oneshot aux service so systemd has a unit to trigger on wake.
	SystemdExecCommandList execList;
	execList.append({ QStringLiteral("/bin/true"), { QStringLiteral("/bin/true") }, false });

	SystemdPropertyList serviceProps;
	serviceProps.append({ QStringLiteral("Description"),
		QDBusVariant(QStringLiteral("Cutie Clock wake target for alarm %1").arg(alarmId)) });
	serviceProps.append({ QStringLiteral("Type"), QDBusVariant(QStringLiteral("oneshot")) });
	serviceProps.append({ QStringLiteral("ExecStart"), QDBusVariant(QVariant::fromValue(execList)) });

	SystemdAuxUnitList auxUnits;
	auxUnits.append({ serviceUnitName(alarmId), serviceProps });

	// Step 4: Call org.freedesktop.systemd1.Manager.StartTransientUnit over system D-Bus.
	QDBusMessage msg = QDBusMessage::createMethodCall(
		QStringLiteral("org.freedesktop.systemd1"),
		QStringLiteral("/org/freedesktop/systemd1"),
		QStringLiteral("org.freedesktop.systemd1.Manager"),
		QStringLiteral("StartTransientUnit"));

	msg << timerUnitName(alarmId)
		<< QStringLiteral("replace")
		<< QVariant::fromValue(timerProps)
		<< QVariant::fromValue(auxUnits);

	QDBusMessage reply = bus.call(msg);
	if (reply.type() == QDBusMessage::ErrorMessage) {
		qWarning() << "[AlarmScheduler] StartTransientUnit failed:" << reply.errorName()
				   << reply.errorMessage();
		return QStringLiteral("Wake D-Bus error: %1").arg(reply.errorMessage());
	}

	const QString wakeLocal = wakeTime.toString(QStringLiteral("HH:mm:ss"));
	qInfo() << "[AlarmScheduler] Scheduled systemd wake timer" << timerUnitName(alarmId)
			<< "for" << wakeLocal << "(25s before alarm)";
	return QStringLiteral("System wake scheduled at %1 (%2s early)")
		.arg(wakeLocal)
		.arg(kWakeLeadSeconds);
}

void AlarmScheduler::cancelWakeup(const QString &alarmId)
{
	QDBusConnection bus = QDBusConnection::systemBus();
	if (!bus.isConnected())
		return;

	QDBusMessage msg = QDBusMessage::createMethodCall(
		QStringLiteral("org.freedesktop.systemd1"),
		QStringLiteral("/org/freedesktop/systemd1"),
		QStringLiteral("org.freedesktop.systemd1.Manager"),
		QStringLiteral("StopUnit"));

	msg << timerUnitName(alarmId) << QStringLiteral("replace");
	bus.asyncCall(msg);
}

void AlarmScheduler::sendNotification(const QString &title, const QString &body)
{
	QDBusConnection bus = QDBusConnection::sessionBus();
	if (!bus.isConnected())
		return;

	// Standard Freedesktop Notifications spec:
	// Notify(app_name, replaces_id, app_icon, summary, body, actions, hints, expire_timeout)
	QDBusMessage msg = QDBusMessage::createMethodCall(
		QStringLiteral("org.freedesktop.Notifications"),
		QStringLiteral("/org/freedesktop/Notifications"),
		QStringLiteral("org.freedesktop.Notifications"),
		QStringLiteral("Notify"));

	QVariantMap hints;
	hints.insert(QStringLiteral("urgency"), static_cast<uchar>(2)); // Critical

	msg << QStringLiteral("Cutie Clock")
		<< static_cast<uint>(0)
		<< QStringLiteral("cutie-clock")
		<< title
		<< body
		<< QStringList()
		<< hints
		<< static_cast<int>(0); // 0 = stay visible until dismissed

	bus.asyncCall(msg);
}
