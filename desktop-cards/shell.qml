import Quickshell
import QtQuick
import "cards"
import "core"
import "services"

Scope {
    id: root
    Theme { id: appTheme }
    RuntimeConfigService { id: appRuntimeConfig }
    LayoutService { id: appLayout }

    MetricsService { id: appMetrics }
    MediaService { id: appMedia }
    PomodoroService { id: appPomodoro }
    TokenGardenService { id: appTokenGarden }
    AiUsageService { id: appAiUsage }
    GradeService { id: appGrade }
    NotesService { id: appNotes }
    HomeworkService { id: appHomework }
    ScheduleService { id: appSchedule }
    WeatherService { id: appWeather; config: appRuntimeConfig.payload.weather || ({}) }
    WorldClockService {
        id: appWorldClock
        cities: (appRuntimeConfig.payload.worldClock && appRuntimeConfig.payload.worldClock.cities) || []
    }

    Variants {
        model: Quickshell.screens
        Scope {
            required property var modelData

            ProfileCard {
                targetScreen: modelData
                theme: appTheme
                layout: appLayout
                avatarSource: appRuntimeConfig.payload.profileImage
                    ? "file://" + appRuntimeConfig.payload.profileImage
                    : (appRuntimeConfig.payload.avatarUrl || "")
            }
            DesktopStack {
                targetScreen: modelData
                theme: appTheme
                metrics: appMetrics
                media: appMedia
                tokenGarden: appTokenGarden
                pomodoro: appPomodoro
                aiService: appAiUsage
                weatherService: appWeather
                worldClockService: appWorldClock
                layout: appLayout
            }
            LeftStack {
                targetScreen: modelData
                theme: appTheme
                notesService: appNotes
                homeworkService: appHomework
                scheduleService: appSchedule
                layout: appLayout
            }
            GradePanel {
                targetScreen: modelData
                theme: appTheme
                service: appGrade
                layout: appLayout
            }
        }
    }
}
