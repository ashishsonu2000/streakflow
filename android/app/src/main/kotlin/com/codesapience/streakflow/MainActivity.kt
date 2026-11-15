package com.codesapience.streakflow

import android.os.Bundle
import androidx.activity.enableEdgeToEdge
import io.flutter.embedding.android.FlutterFragmentActivity

// Edge-to-edge on every Android version, not only Android 15+, where
// apps targeting SDK 35 get it by default. This also clears Play
// Console's "Edge-to-edge may not display for all users" warning.
// Flutter already lays out under the system bars (Scaffold/SafeArea
// handle the insets), so the UI doesn't change on Android 15+.
//
// enableEdgeToEdge() is an androidx ComponentActivity extension, so
// this extends FlutterFragmentActivity instead of FlutterActivity.
class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
    }
}
