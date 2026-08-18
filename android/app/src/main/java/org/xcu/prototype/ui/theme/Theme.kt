package org.xcu.prototype.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color

/** Tokens from design-system/MASTER.md. Screens must use these, not raw hex. */
@Immutable
data class XcuColors(
    val navy: Color,
    val onPrimary: Color,
    val brandRed: Color,
    val onRed: Color,
    val background: Color,
    val surface: Color,
    val foreground: Color,
    val muted: Color,
    val border: Color,
    val success: Color,
    val heroNavy: Color,
)

private val LightTokens = XcuColors(
    navy = Color(0xFF001A41),
    onPrimary = Color(0xFFFFFFFF),
    brandRed = Color(0xFFB42318),
    onRed = Color(0xFFFFFFFF),
    background = Color(0xFFF4F6F9),
    surface = Color(0xFFFFFFFF),
    foreground = Color(0xFF0B1524),
    muted = Color(0xFF5C6B80),
    border = Color(0xFFD7DEE8),
    success = Color(0xFF0E7A4A),
    heroNavy = Color(0xFF001A41),
)

private val DarkTokens = XcuColors(
    navy = Color(0xFF7EA2D6),
    onPrimary = Color(0xFFFFFFFF),
    brandRed = Color(0xFFF97066),
    onRed = Color(0xFF1A0504),
    background = Color(0xFF070B14),
    surface = Color(0xFF121A2B),
    foreground = Color(0xFFF8FAFC),
    muted = Color(0xFF94A3B8),
    border = Color(0xFF2A3548),
    success = Color(0xFF3DDC97),
    heroNavy = Color(0xFF0B1526),
)

val LocalXcuColors = staticCompositionLocalOf { LightTokens }

val XcuThemeColors: XcuColors
    @Composable get() = LocalXcuColors.current

@Composable
fun XcuTheme(content: @Composable () -> Unit) {
    val dark = isSystemInDarkTheme()
    val tokens = if (dark) DarkTokens else LightTokens
    val scheme = if (dark) {
        darkColorScheme(
            primary = tokens.navy,
            onPrimary = tokens.onPrimary,
            error = tokens.brandRed,
            onError = tokens.onRed,
            background = tokens.background,
            surface = tokens.surface,
            onBackground = tokens.foreground,
            onSurface = tokens.foreground,
            outline = tokens.border,
        )
    } else {
        lightColorScheme(
            primary = tokens.navy,
            onPrimary = tokens.onPrimary,
            error = tokens.brandRed,
            onError = tokens.onRed,
            background = tokens.background,
            surface = tokens.surface,
            onBackground = tokens.foreground,
            onSurface = tokens.foreground,
            outline = tokens.border,
        )
    }
    CompositionLocalProvider(LocalXcuColors provides tokens) {
        MaterialTheme(colorScheme = scheme, content = content)
    }
}
