package com.example.helpy_flutter

import android.app.Activity
import android.os.Build
import android.os.Bundle
import android.view.ViewGroup
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

class HealthRationaleActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val density = resources.displayMetrics.density
        val margin = (24 * density).toInt()
        val content = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(margin, margin * 2, margin, margin)
        }
        val title = TextView(this).apply {
            text = "Datos de salud en Helpy"
            textSize = 26f
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                isAccessibilityHeading = true
            }
        }
        val explanation = TextView(this).apply {
            text = "Si autorizas a Helpy en Health Connect, el diario sincroniza tus pasos, calorías activas e hidratación (agua) desde tu reloj o app de salud (Honor Health, Huawei Health, Samsung Health, Garmin, Xiaomi o Wear OS), y puede registrar los vasos de agua que anotes en Helpy. Tus datos se mantienen privados en tu dispositivo y puedes revocar el permiso en cualquier momento desde Health Connect."
            textSize = 17f
            setPadding(0, margin, 0, margin)
        }
        val close = Button(this).apply {
            text = "Cerrar"
            setOnClickListener { finish() }
        }
        content.addView(title)
        content.addView(explanation)
        content.addView(close)
        setContentView(ScrollView(this).apply {
            addView(content, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        })
    }
}
