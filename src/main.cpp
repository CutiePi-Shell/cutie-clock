#include <QGuiApplication>
#include <QLocale>
#include <QQmlApplicationEngine>
#include <QQmlEngine>
#include <QTranslator>

#include "alarmmanager.h"

int main(int argc, char *argv[])
{
	QGuiApplication app(argc, argv);
	app.setApplicationName(QStringLiteral("cutie-clock"));
	app.setOrganizationName(QStringLiteral("Cutie"));

	QTranslator translator;
	(void)translator.load(QStringLiteral(":/i18n/cutie-clock_") + QLocale::system().name());
	app.installTranslator(&translator);

	// Expose AlarmManager as a QML singleton: import Cutie.Clock
	qmlRegisterSingletonType<AlarmManager>(
		"Cutie.Clock", 1, 0, "AlarmManager",
		[](QQmlEngine *, QJSEngine *) -> QObject * { return new AlarmManager(); });

	QQmlApplicationEngine engine;
	const QUrl url(QStringLiteral("qrc:/main.qml"));
	QObject::connect(
		&engine, &QQmlApplicationEngine::objectCreated, &app,
		[url](QObject *obj, const QUrl &objUrl) {
			if (!obj && url == objUrl)
				QCoreApplication::exit(-1);
		},
		Qt::QueuedConnection);
	engine.load(url);

	return app.exec();
}
