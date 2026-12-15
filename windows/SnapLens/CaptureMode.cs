namespace SnapLens;

public enum ShotAction { copy, save, ocr, describe, share, lens, qr }
public enum CaptureMode { Standard, Anonymous }
public static class CapturePolicy
{
    public static bool RecordsHistory(this CaptureMode mode) => mode == CaptureMode.Standard;
    public static bool Allows(this CaptureMode mode, ShotAction action) => mode.RecordsHistory() || action == ShotAction.copy;
}
