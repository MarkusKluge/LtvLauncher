package com.leanbitlab.ltvL;

import android.accessibilityservice.AccessibilityService;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.view.InputDevice;
import android.view.KeyEvent;

public class LauncherAccessibilityService extends AccessibilityService {
    // LOCAL: the Netflix button of the NVIDIA SHIELD remote (Vendor_0955_Product_7217.kl maps it to BUTTON_12)
    private static final int NVIDIA_VENDOR_ID = 0x0955;

    private boolean dreaming;
    /** The pressed key was consumed on its way down, so its release has to be consumed as well. */
    private boolean homeConsumed;
    private boolean netflixConsumed;

    private final BroadcastReceiver dreamReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            dreaming = Intent.ACTION_DREAMING_STARTED.equals(intent.getAction());
        }
    };

    @Override
    protected void onServiceConnected() {
        IntentFilter filter = new IntentFilter(Intent.ACTION_DREAMING_STARTED);
        filter.addAction(Intent.ACTION_DREAMING_STOPPED);
        registerReceiver(dreamReceiver, filter);
    }

    @Override
    public boolean onUnbind(Intent intent) {
        unregisterReceiver(dreamReceiver);
        return super.onUnbind(intent);
    }

    @Override
    public void onAccessibilityEvent(android.view.accessibility.AccessibilityEvent event) {
        // Not used
    }

    @Override
    public void onInterrupt() {
        // Not used
    }

    @Override
    protected boolean onKeyEvent(KeyEvent event) {
        if (event.getKeyCode() == KeyEvent.KEYCODE_BUTTON_12 && isNvidiaRemote(event)) {
            if (event.getAction() == KeyEvent.ACTION_DOWN && event.getRepeatCount() == 0) {
                netflixConsumed = isNetflixButtonDisabled();
            }
            return netflixConsumed;
        }
        if (event.getKeyCode() == KeyEvent.KEYCODE_HOME) {
            if (event.getAction() == KeyEvent.ACTION_DOWN && event.getRepeatCount() == 0) {
                // LOCAL: as the real home app Android opens us anyway. Consuming Home would only break
                // the system's own gestures (double press for recent apps, long press).
                homeConsumed = !isDefaultHome();
            }
            if (!homeConsumed) {
                return super.onKeyEvent(event);
            }
            if (event.getAction() == KeyEvent.ACTION_DOWN) {
                // A consumed Home never wakes the screensaver, which would stay on top of us.
                if (dreaming && event.getRepeatCount() == 0) {
                    performGlobalAction(GLOBAL_ACTION_BACK);
                }
                Intent intent = new Intent(this, MainActivity.class);
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
                startActivity(intent);
            }
            return true; // Consume Home key event
        }
        return super.onKeyEvent(event);
    }

    private static boolean isNvidiaRemote(KeyEvent event) {
        InputDevice device = event.getDevice();
        return device == null || device.getVendorId() == NVIDIA_VENDOR_ID;
    }

    private boolean isNetflixButtonDisabled() {
        // shared_preferences stores Flutter keys in this file with a "flutter." prefix.
        return getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                .getBoolean("flutter.netflix_button_disabled", true);
    }

    private boolean isDefaultHome() {
        ResolveInfo home = getPackageManager().resolveActivity(
                new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME), PackageManager.MATCH_DEFAULT_ONLY);
        return home != null && home.activityInfo != null && getPackageName().equals(home.activityInfo.packageName);
    }
}
