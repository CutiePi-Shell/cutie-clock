#pragma once

#include <QDateTime>
#include <QObject>
#include <QString>

// AlarmScheduler handles two D-Bus tasks for the Clock app:
//   1. Asking systemd (org.freedesktop.systemd1) to wake the device from suspend
//      25 seconds BEFORE an alarm goes off (using a transient timer with WakeSystem=true).
//   2. Showing a desktop notification (org.freedesktop.Notifications) when an alarm rings.
//
// Keeping all D-Bus code in this small class makes it easy to read or swap out
// if a device uses a different power/wake daemon later.
class AlarmScheduler : public QObject {
	Q_OBJECT

public:
	// Wake the device 25 seconds early (within the 20-30s requirement)
	// so the system and audio stack are ready before the alarm rings.
	static constexpr int kWakeLeadSeconds = 25;

	explicit AlarmScheduler(QObject *parent = nullptr);

	// Schedule a systemd transient timer that wakes the system early.
	// Returns a short human-readable status message (e.g. for UI / logs).
	QString scheduleWakeup(const QString &alarmId, const QDateTime &alarmTime);

	// Cancel a previously scheduled systemd wake timer.
	void cancelWakeup(const QString &alarmId);

	// Send a standard desktop notification on the session D-Bus.
	void sendNotification(const QString &title, const QString &body);

private:
	static QString timerUnitName(const QString &alarmId);
	static QString serviceUnitName(const QString &alarmId);
};
