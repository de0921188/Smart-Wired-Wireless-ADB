package org.qingcode.smartadb.tile;

import android.service.quicksettings.Tile;
import android.service.quicksettings.TileService;
import android.provider.Settings;
import android.os.Handler;
import android.os.Looper;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;

public final class WirelessTile extends TileService {
    private final AtomicBoolean busy = new AtomicBoolean();
    private final Handler ui = new Handler(Looper.getMainLooper());

    private boolean enabled() {
        return Settings.Global.getInt(getContentResolver(),"adb_wifi_enabled",0)==1;
    }

    private void render(boolean error) {
        Tile tile = getQsTile();
        if (tile == null) return;
        tile.setState(busy.get() ? Tile.STATE_UNAVAILABLE :
            enabled() ? Tile.STATE_ACTIVE : Tile.STATE_INACTIVE);
        tile.setSubtitle(error ? "Check root / WebUI" : busy.get() ? "…" : "TLS");
        tile.updateTile();
    }

    @Override public void onStartListening() { render(false); }

    @Override public void onClick() {
        if (isLocked()) unlockAndRun(this::toggle);
        else toggle();
    }

    private void toggle() {
        if (isLocked() || !busy.compareAndSet(false,true)) return;
        boolean before = enabled();
        render(false);
        new Thread(() -> {
            boolean ok=false;
            try {
                String dir="/data/adb/modules/smart_wired_wireless_adb";
                String cmd="cd "+dir+" && test ! -e disable && test ! -e remove && sh "+dir+
                    "/control.sh "+(before ? "stop" : "tile_enable");
                Process p=new ProcessBuilder("su","-c",cmd).start();
                if (p.waitFor(20,TimeUnit.SECONDS)) ok=p.exitValue()==0;
                else p.destroy();
            } catch(Exception ignored) { }
            boolean failed=!ok;
            ui.post(() -> { busy.set(false);render(failed || enabled()==before); });
        }).start();
    }
}
