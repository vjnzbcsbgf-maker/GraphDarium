// SPDX-License-Identifier: GPL-2.0-or-later
package app.graphdarium.setup;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;

/**
 * Puts the screen lock in place of the setup wizard's biometric step. The guest has no biometric
 * sensor, so Settings cancels that step and the wizard returns to the page before it for ever.
 */
public final class BiometricStepActivity extends Activity {
    private static final String SETTINGS = "com.android.settings";

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        if (state != null) {
            return; // Recreated while the step below is open: its result is still to come.
        }
        Intent asked = getIntent();
        if (asked.getBooleanExtra("isSetupFlow", false)) {
            Intent lock = new Intent("com.android.settings.SETUP_LOCK_SCREEN").setPackage(SETTINGS);
            startActivityForResult(lock.putExtras(asked), 1);
            return;
        }
        startActivity(new Intent(asked)
                .setClassName(SETTINGS, SETTINGS + ".biometrics.BiometricEnrollActivity")
                .setFlags(Intent.FLAG_ACTIVITY_FORWARD_RESULT));
        finish();
    }

    @Override
    protected void onActivityResult(int request, int result, Intent data) {
        // Skip ends the screen lock step as cancelled too, which the wizard answers by going back.
        setResult(result == RESULT_CANCELED ? RESULT_FIRST_USER : result, data);
        finish();
    }
}
