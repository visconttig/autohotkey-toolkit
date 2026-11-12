#NoEnv
#Persistent
#SingleInstance Force
SetBatchLines, -1

; ============================================================
; VolumeGuard
; AutoHotkey v1
;
; PURPOSE
;   Maintain the Windows master volume according to the
;   currently selected default playback device.
;
; BEHAVIOR
;   1. Detect changes to the default playback device.
;   2. Identify whether the active endpoint is the fallback
;      Realtek device or another audio device.
;   3. Select the appropriate target volume.
;   4. Wait for Windows/audio device to settle.
;   5. Apply the selected target volume.
;   6. Verify the volume and retry if necessary.
;   7. Protect the accepted volume against unexpected changes.
;
; VOLUME PROFILES
;   External/connected device -> ConnectedTargetVolume
;   Realtek fallback device   -> NoDeviceTargetVolume
;
; IMPORTANT
;   Volume protection remains active between device changes.
;   Device restoration temporarily suspends volume protection
;   to avoid interference with intentional volume adjustments.
;
; DEPENDENCIES
;   VA.ahk (Vista Audio library)
; ============================================================

#Include %A_ScriptDir%\VA.ahk


; ============================================================
; CONFIGURATION
; ============================================================

; ------------------------------------------------------------
; VOLUME PROFILES
; ------------------------------------------------------------

; Target volume when an external/non-fallback audio device
; becomes the default playback device.
ConnectedTargetVolume := 80

; Target volume when the Realtek fallback device becomes
; the default playback device (no external device connected).
NoDeviceTargetVolume := 0

; Friendly-name fragment identifying the fallback device.
;
; Using a substring instead of an exact match allows Windows
; to include additional text in the endpoint's friendly name.
;
; Example:
;   Speakers (2- Realtek(R) Audio)
;
NoDeviceName := "2- Realtek(R) Audio"


; ------------------------------------------------------------
; DEVICE MONITORING
; ------------------------------------------------------------

; How often to check the current default playback device.
CheckInterval := 500

; Wait this long after a device change before applying volume.
;
; This gives Windows time to finish connecting/disconnecting
; and changing the active audio endpoint.
DeviceSettleDelay := 1500


; ------------------------------------------------------------
; VOLUME RESTORATION
; ------------------------------------------------------------

; How often to verify the volume after restoring it.
RetryInterval := 500

; Maximum number of verification attempts.
RetryCount := 4


; ------------------------------------------------------------
; VOLUME PROTECTION
; ------------------------------------------------------------

; How often to check the Windows master volume.
; A shorter interval improves responsiveness but uses more polling.
VolumeCheckInterval := 50

; Maximum accepted difference between observed volume samples.
; Changes GREATER than this value trigger restoration.
; Both increases and decreases are protected.
MaxAcceptedVolumeStep := 5


; ============================================================
; STATE
; ============================================================

LogFile := A_ScriptDir "\VolumeGuard.log"

; ------------------------------------------------------------
; Current playback device
; ------------------------------------------------------------

CurrentDevice := VA_GetDevice("playback")

if (CurrentDevice)
{
    LastDeviceName := VA_GetDeviceName(CurrentDevice)
    ObjRelease(CurrentDevice)
}
else
{
    LastDeviceName := ""
}

; ------------------------------------------------------------
; Volume protection state
; ------------------------------------------------------------

; Baseline volume accepted as legitimate.
SoundGet, LastAcceptedVolume

; Guards against our own volume-restoration operations.
VolumeGuardChangingVolume := false

; Suspends volume monitoring while device restoration runs.
DeviceRestoreInProgress := false

; Target selected for the next device restoration.
PendingTargetVolume := ConnectedTargetVolume

; Target currently being applied and verified.
RestoreTargetVolume := ConnectedTargetVolume


; ============================================================
; START MONITORING
; ============================================================

SetTimer, MonitorDevice, %CheckInterval%
SetTimer, MonitorVolume, %VolumeCheckInterval%

return


; ============================================================
; TIMER: Monitor Playback Device
; ============================================================

MonitorDevice:

Device := VA_GetDevice("playback")

if (Device)
{
    CurrentDeviceName := VA_GetDeviceName(Device)

    ObjRelease(Device)

    ; --------------------------------------------------------
    ; Detect playback-device change
    ; --------------------------------------------------------

    if (CurrentDeviceName != LastDeviceName)
    {
        ; ----------------------------------------------------
        ; Select the appropriate volume profile.
        ;
        ; Realtek fallback = no external device connected.
        ; Any other default endpoint = connected profile.
        ; ----------------------------------------------------

        if (InStr(CurrentDeviceName, NoDeviceName))
        {
            PendingTargetVolume := NoDeviceTargetVolume

            ToolTip, Audio device changed:`n%CurrentDeviceName%`nProfile: NO DEVICE`nTarget: %PendingTargetVolume%`%
        }
        else
        {
            PendingTargetVolume := ConnectedTargetVolume

            ToolTip, Audio device changed:`n%CurrentDeviceName%`nProfile: CONNECTED`nTarget: %PendingTargetVolume%`%
        }

        SetTimer, RemoveToolTip, -3000

        ; ----------------------------------------------------
        ; Suspend volume monitoring until restoration finishes.
        ; ----------------------------------------------------

        DeviceRestoreInProgress := true

        ; Cancel any previous verification cycle.
        ; A newer device change takes priority.
        SetTimer, VerifyRestoredVolume, Off

        ; ----------------------------------------------------
        ; Schedule a fresh restoration after Windows settles.
        ;
        ; A negative timer period executes the label once.
        ; ----------------------------------------------------

        SetTimer, RestoreAfterDeviceChange, % -DeviceSettleDelay

        ; Remember the new device.
        LastDeviceName := CurrentDeviceName
    }
}

return


; ============================================================
; TIMER: Monitor Master Volume
; ============================================================

MonitorVolume:

; The existing device-change restoration takes priority.
if (DeviceRestoreInProgress || VolumeGuardChangingVolume)
{
    return
}

SoundGet, CurrentVolume

; Ignore invalid readings rather than corrupting the baseline.
if CurrentVolume is not number
{
    return
}

; Compare against the last ACCEPTED volume, not the previous
; raw sample. Suspicious values must never become the baseline.
VolumeDifference := Abs(CurrentVolume - LastAcceptedVolume)

if (VolumeDifference > MaxAcceptedVolumeStep)
{
    ; --------------------------------------------------------
    ; Unexpected volume change detected.
    ;
    ; Restore the last accepted volume. Do NOT accept the
    ; suspicious value, even temporarily.
    ; --------------------------------------------------------

    VolumeGuardChangingVolume := true
    SoundSet, %LastAcceptedVolume%
    VolumeGuardChangingVolume := false
}
else
{
    ; Accept small changes, including sequential user steps.
    ; Exactly 5 percentage points is permitted.
    LastAcceptedVolume := CurrentVolume
}

return


; ============================================================
; RESTORE VOLUME AFTER DEVICE CHANGE
; ============================================================

RestoreAfterDeviceChange:

; Disable this one-shot timer.
SetTimer, RestoreAfterDeviceChange, Off

; ------------------------------------------------------------
; Capture the target selected when the device change occurred.
;
; This prevents the verification cycle from accidentally
; using a different profile if another change is detected.
; ------------------------------------------------------------

RestoreTargetVolume := PendingTargetVolume

; ------------------------------------------------------------
; First volume restoration.
; ------------------------------------------------------------

VolumeGuardChangingVolume := true
SoundSet, %RestoreTargetVolume%
VolumeGuardChangingVolume := false

; The selected target becomes the accepted baseline.
LastAcceptedVolume := RestoreTargetVolume

; Start verification/retry cycle.
RestoreAttempts := 1

SetTimer, VerifyRestoredVolume, %RetryInterval%

return


; ============================================================
; VERIFY VOLUME
; ============================================================

VerifyRestoredVolume:

SoundGet, VerifyVolume

; ------------------------------------------------------------
; If Windows/device changed the volume after our first
; SoundSet, force it back to the selected target.
; ------------------------------------------------------------

if (VerifyVolume != RestoreTargetVolume)
{
    VolumeGuardChangingVolume := true
    SoundSet, %RestoreTargetVolume%
    VolumeGuardChangingVolume := false
}

; Keep the accepted baseline aligned with the selected target.
LastAcceptedVolume := RestoreTargetVolume

RestoreAttempts++

; ------------------------------------------------------------
; Stop checking after RetryCount attempts.
; ------------------------------------------------------------

if (RestoreAttempts > RetryCount)
{
    SetTimer, VerifyRestoredVolume, Off

    ; Resume monitoring after the restoration cycle.
    DeviceRestoreInProgress := false

    ; Refresh the baseline from the actual reported volume.
    SoundGet, LastAcceptedVolume
}

return


; ============================================================
; TOOLTIP REMOVER
; ============================================================

RemoveToolTip:

ToolTip

return