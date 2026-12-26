import argparse
from io import BytesIO
from pathlib import Path

from PIL import Image
from playwright.sync_api import sync_playwright

GOLD = (255, 208, 89)
INK = (21, 22, 37)


def check_mobile(browser, url, viewport, device_scale, captures, rotate=False):
    width, height = viewport
    context = browser.new_context(
        viewport={"width": width, "height": height},
        is_mobile=True,
        has_touch=True,
        device_scale_factor=device_scale,
    )
    page = context.new_page()
    errors = []
    page.on("pageerror", lambda error: errors.append(str(error)))
    page.on("console", lambda message: errors.append(message.text)
            if "SCRIPT ERROR" in message.text else None)
    page.goto(url, wait_until="domcontentloaded")
    page.locator("#status").wait_for(state="detached", timeout=45000)
    assert page.locator("#canvas").bounding_box() == {
        "x": 0, "y": 0, "width": width, "height": height,
    }
    cdp = context.new_cdp_session(page)
    y = height - 38
    button_width = min(86, (width - 50) / 5)
    gas_x = round(width - 10 - button_width / 2)
    left_x = round(10 + button_width / 2)
    right_x = round(left_x + button_width + 6)
    brake_x = round(gas_x - 2 * (button_width + 6))
    drift_x = round(gas_x - button_width - 6)

    def frame(label=None):
        png = page.screenshot(scale="css")
        if captures and label:
            (captures / f"{width}x{height}-{label}.png").write_bytes(png)
        return Image.open(BytesIO(png)).convert("RGB")

    def button(image, x):
        return image.getpixel((x, y - 12))

    def speed_bar(image):
        narrow = width < 500
        inset = 12 if narrow else 20
        panel_width = 130 if narrow else 210
        edge = 14 if width < 880 else 32
        start = width - edge - panel_width + inset
        return sum(image.getpixel((x, height - 101)) == GOLD
                   for x in range(start, start + panel_width - 2 * inset - 7))

    def touch(kind, *points, steering_y=None):
        cdp.send("Input.dispatchTouchEvent", {
            "type": f"touch{kind}",
            "touchPoints": [
                {"id": ident, "x": x, "y": steering_y if ident == 1 and steering_y is not None else y}
                for ident, x in points
            ],
        })

    def expect_frame(check, label):
        for _ in range(14):
            image = frame()
            if check(image):
                if captures:
                    image.save(captures / f"{width}x{height}-{label}.png")
                return image
        raise AssertionError(f"{width}x{height}: {label} did not render")

    before = expect_frame(lambda image: button(image, gas_x) == INK, "start")
    for point in ((width // 2, 5), (width // 2, height - 6), (4, height // 2), (width - 5, height // 2)):
        assert before.getpixel(point) != (0, 0, 0), f"letterboxing at {point}"
    touch("Start", (0, gas_x))
    expect_frame(lambda image: button(image, gas_x) == GOLD and speed_bar(image) > 12, "accelerating")
    touch("Start", (0, gas_x), (1, left_x), (2, drift_x))
    expect_frame(lambda image: all(button(image, x) == GOLD for x in (gas_x, left_x, drift_x)), "drifting")
    touch("Move", (0, gas_x), (1, left_x), (2, drift_x), steering_y=y - 48)
    touch("Move", (0, gas_x), (1, right_x), (2, drift_x), steering_y=y - 48)
    expect_frame(lambda image: button(image, left_x) == INK and button(image, right_x) == GOLD, "steering")
    touch("End")
    released = expect_frame(lambda image: all(button(image, x) == INK for x in (gas_x, right_x, drift_x)), "released")
    touch("Start", (0, brake_x))
    expect_frame(lambda image: button(image, brake_x) == GOLD and speed_bar(image) < speed_bar(released), "braking")
    touch("Cancel")
    expect_frame(lambda image: button(image, brake_x) == INK, "cancelled")
    if rotate:
        touch("Start", (0, gas_x), (1, left_x))
        expect_frame(lambda image: button(image, gas_x) == GOLD and button(image, left_x) == GOLD, "before-rotation")
        width, height = height, width
        page.set_viewport_size({"width": width, "height": height})
        gas_x = round(width - 10 - min(86, (width - 50) / 5) / 2)
        y = height - 38
        expect_frame(lambda image: image.size == (width, height) and button(image, gas_x) == INK, "rotation-cleared-held-input")
        touch("Cancel")
        touch("Start", (0, gas_x))
        expect_frame(lambda image: button(image, gas_x) == GOLD and speed_bar(image) > 12, "rotation-resumed-racing")
        touch("End")
    assert not errors, errors
    print(f"{viewport[0]}x{viewport[1]} @ {device_scale}x: fills viewport; gas, multi-touch drift/steering, brake and cancel responded")
    if rotate:
        print(f"Rotated without reload to {width}x{height}; held input cleared and touch driving resumed")
    context.close()


SIZES = {
    "small": ((320, 568), 2),
    "portrait": ((390, 844), 3),
    "short-landscape": ((568, 320), 2),
    "landscape": ((844, 390), 2),
}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("url")
    parser.add_argument("--chrome", help="Use a system Chrome instead of Playwright Chromium")
    parser.add_argument("--captures", type=Path)
    parser.add_argument("--size", choices=SIZES, action="append")
    args = parser.parse_args()
    if args.captures:
        args.captures.mkdir(parents=True, exist_ok=True)

    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(
            executable_path=args.chrome,
            args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"],
        )
        for size in args.size or SIZES:
            viewport, scale = SIZES[size]
            check_mobile(browser, args.url, viewport, scale, args.captures, rotate=size == "portrait")
        browser.close()


if __name__ == "__main__":
    main()
