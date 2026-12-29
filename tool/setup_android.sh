#!/bin/sh
# Creates the Android project files used by the CI builds.
set -e
flutter create --platforms=android --project-name bravetalk --org com.kiranfarwa .
rm -f test/widget_test.dart analysis_options.yaml
M=android/app/src/main/AndroidManifest.xml
sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.RECORD_AUDIO"/>\n    <queries>\n        <intent><action android:name="android.speech.RecognitionService"/></intent>\n        <intent><action android:name="android.intent.action.TTS_SERVICE"/></intent>\n    </queries>\n    <application#' $M
sed -i 's#android:label="bravetalk"#android:label="BraveTalk"#' $M
# Android lint crashes on Firebase plugin sources (a bug in the lint tool), so skip that release check.
printf '\nsubprojects {\n    tasks.matching { it.name.startsWith("lintVital") }.configureEach { enabled = false }\n}\n' >> android/build.gradle.kts
for d in mdpi hdpi xhdpi xxhdpi xxxhdpi; do cp assets/icon/$d.png android/app/src/main/res/mipmap-$d/ic_launcher.png; done
