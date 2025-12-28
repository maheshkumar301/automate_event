package com.example.automate_event

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.graphics.Path
import android.graphics.PixelFormat
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.view.*
import android.view.accessibility.AccessibilityEvent
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import android.util.Log

class MyAccessibilityService : AccessibilityService() {
    private var windowManager: WindowManager? = null
    private var floatingView: View? = null
    private var isAutomating = false
    private var currentInterval = 3 

    private var startDot: View? = null
    private var endDot: View? = null

    companion object {
        var currentPackage: String? = null
        var instance: MyAccessibilityService? = null
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
    }

    override fun onDestroy() {
        instance = null
        hideOverlay()
        removeDots()
        super.onDestroy()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event?.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            currentPackage = event.packageName?.toString()
        }
    }

    override fun onInterrupt() {}

    // --- GESTURE FUNCTIONS ---

    fun performSwipe(startX: Float, startY: Float, endX: Float, endY: Float, duration: Long) {
        // Briefly hide dots to ensure the gesture is registered
        setDotsVisibility(View.GONE)

        val path = Path().apply {
            moveTo(startX, startY)
            lineTo(endX, endY)
        }
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, duration))
            .build()

        dispatchGesture(gesture, object : GestureResultCallback() {
            override fun onCompleted(gestureDescription: GestureDescription?) {
                setDotsVisibility(View.VISIBLE)
            }
            override fun onCancelled(gestureDescription: GestureDescription?) {
                setDotsVisibility(View.VISIBLE)
            }
        }, null)
    }

    fun performTap(x: Float, y: Float) {
        setDotsVisibility(View.GONE)

        val path = Path().apply { moveTo(x, y) }
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, 100))
            .build()

        dispatchGesture(gesture, object : GestureResultCallback() {
            override fun onCompleted(gestureDescription: GestureDescription?) {
                setDotsVisibility(View.VISIBLE)
            }
            override fun onCancelled(gestureDescription: GestureDescription?) {
                setDotsVisibility(View.VISIBLE)
            }
        }, null)
    }

    private fun setDotsVisibility(visibility: Int) {
        startDot?.visibility = visibility
        endDot?.visibility = visibility
    }

    // --- OVERLAY PREVIEW LOGIC ---

    fun updateTargetPreview(x: Float, y: Float, isVisible: Boolean, isSwipe: Boolean = false, ex: Float = 0f, ey: Float = 0f) {
        if (!isVisible) {
            removeDots()
            return
        }

        if (isSwipe) {
            startDot = drawOrUpdateDot(startDot, x, y, Color.GREEN)
            endDot = drawOrUpdateDot(endDot, ex, ey, Color.RED)
        } else {
            startDot = drawOrUpdateDot(startDot, x, y, Color.BLUE)
            // Remove end dot if we switched from swipe to tap
            endDot?.let { windowManager?.removeView(it); endDot = null }
        }
    }

    private fun removeDots() {
        startDot?.let { windowManager?.removeView(it); startDot = null }
        endDot?.let { windowManager?.removeView(it); endDot = null }
    }

    private fun drawOrUpdateDot(dotView: View?, x: Float, y: Float, color: Int): View {
        var view = dotView
        val size = 70 
        if (view == null) {
            view = View(this).apply {
                val shape = GradientDrawable()
                shape.shape = GradientDrawable.OVAL
                shape.setColor(color)
                shape.setAlpha(180) 
                background = shape
            }
            val params = WindowManager.LayoutParams(
                size, size,
                WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or 
                WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                PixelFormat.TRANSLUCENT
            ).apply {
                gravity = Gravity.TOP or Gravity.START
                this.x = x.toInt() - (size / 2)
                this.y = y.toInt() - (size / 2)
            }
            windowManager?.addView(view, params)
        } else {
            val params = view.layoutParams as WindowManager.LayoutParams
            params.x = x.toInt() - (size / 2)
            params.y = y.toInt() - (size / 2)
            windowManager?.updateViewLayout(view, params)
        }
        return view!!
    }

    // --- MAIN CONTROL BUBBLE ---

    fun showOverlay(onToggle: (Boolean, Int) -> Unit) {
        if (floatingView != null) return

        val inflater = LayoutInflater.from(this)
        // Ensure R.layout.overlay_layout exists in your res/layout folder
        floatingView = inflater.inflate(R.layout.overlay_layout, null)

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = 100
            y = 100
        }

        val settingsModal = floatingView!!.findViewById<View>(R.id.settings_modal)
        val container = floatingView!!.findViewById<LinearLayout>(R.id.bubble_container)
        val btnControl = floatingView!!.findViewById<TextView>(R.id.btn_control)
        val txtTimerVal = floatingView!!.findViewById<TextView>(R.id.txt_timer_val)
        val btnPlus = floatingView!!.findViewById<Button>(R.id.btn_plus)
        val btnMinus = floatingView!!.findViewById<Button>(R.id.btn_minus)

        btnPlus.setOnClickListener {
            currentInterval++
            txtTimerVal.text = "${currentInterval}s"
        }
        btnMinus.setOnClickListener {
            if (currentInterval > 1) {
                currentInterval--
                txtTimerVal.text = "${currentInterval}s"
            }
        }

        floatingView!!.setOnTouchListener(object : View.OnTouchListener {
            private var initialX: Int = 0
            private var initialY: Int = 0
            private var initialTouchX: Float = 0.0f
            private var initialTouchY: Float = 0.0f
            private var isDragging = false

            override fun onTouch(v: View, event: MotionEvent): Boolean {
                when (event.action) {
                    MotionEvent.ACTION_DOWN -> {
                        initialX = params.x
                        initialY = params.y
                        initialTouchX = event.rawX
                        initialTouchY = event.rawY
                        isDragging = false
                        return true
                    }
                    MotionEvent.ACTION_MOVE -> {
                        val dx = (event.rawX - initialTouchX).toInt()
                        val dy = (event.rawY - initialTouchY).toInt()
                        if (Math.abs(dx) > 10 || Math.abs(dy) > 10) {
                            params.x = initialX + dx
                            params.y = initialY + dy
                            windowManager?.updateViewLayout(floatingView, params)
                            isDragging = true
                        }
                        return true
                    }
                    MotionEvent.ACTION_UP -> {
                        if (!isDragging) {
                            if (settingsModal.visibility == View.GONE) {
                                settingsModal.visibility = View.VISIBLE
                            } else {
                                settingsModal.visibility = View.GONE
                                isAutomating = !isAutomating
                                
                                if (isAutomating) {
                                    btnControl.text = "■"
                                    container.setBackgroundResource(R.drawable.bubble_shape_red)
                                } else {
                                    btnControl.text = "▶"
                                    container.setBackgroundResource(R.drawable.bubble_shape)
                                }
                                onToggle(isAutomating, currentInterval)
                            }
                        }
                        return true
                    }
                }
                return false
            }
        })

        windowManager?.addView(floatingView, params)
    }

    fun hideOverlay() {
        floatingView?.let {
            windowManager?.removeView(it)
            floatingView = null
        }
    }
}