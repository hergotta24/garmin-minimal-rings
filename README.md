# Minimal Rings — Garmin Forerunner 265 Watch Face

A minimal, warm-toned Connect IQ watch face based on the approved concept for the 416×416 AMOLED Forerunner 265.

## Implemented in the first build

- Large 12/24-hour time
- Weekday and date
- Cached Garmin weather temperature
- Battery percentage
- Current heart rate and pixel waveform
- Small progress rings for steps, weekly active minutes, and Body Battery
- Dedicated sleep-score row
- Reduced always-on display with minute-based pixel shifting
- AMOLED-first black background and restrained palette

## Sleep score limitation

Garmin documents `COMPLICATION_TYPE_SLEEP_SCORE` at Connect IQ API 6.0.2. The Forerunner 265 is listed at API 5.2, so this project cannot safely read that complication directly. The initial build exposes a manual `SleepScore` setting and displays `--` by default. We will replace the fallback if physical-device testing reveals a supported source.

## Build on Windows

1. Install Visual Studio Code and Garmin's Monkey C extension.
2. Install the current Connect IQ SDK with SDK Manager.
3. Download the `fr265` device definition.
4. Generate a developer key using `Monkey C: Generate a Developer Key`.
5. Open this folder in VS Code.
6. Run `Monkey C: Run Project` and select the Forerunner 265 simulator.
7. Build a device package with `Monkey C: Build for Device` when simulator validation passes.

CLI equivalent after setting the SDK paths:

```powershell
monkeyc -d fr265 -f monkey.jungle -o bin\MinimalRings.prg -y <developer-key.der>
monkeydo bin\MinimalRings.prg fr265
```

## Project status

Source and resources are assembled and XML/static validation passes on the Raspberry Pi. The Garmin compiler and simulator are not available for ARM Linux, and the Windows laptop was offline when this scaffold was created. The next validation gate is a real `monkeyc` build on Windows, followed by simulator and physical-watch testing.
