"""GAME 앱 아이콘 PNG를 만든다 (Figma `07 앱 아이콘`, 노드 12:2 와 같은 모양).

모양: 흰 바탕 가운데 굵은 `GAME`(Inter Bold, 자간 -3%, DAY와 같은 먹색 #1E1E1E) + 글자 아래 먹색 밑줄.
iOS 다크 모드용은 투명 바탕 + 흰 글자(바탕은 iOS가 깐다), 틴트용은 검은 바탕 + 흰 글자.
그라데이션·그림자·다른 색은 없다. AI·외부 이미지 서비스 없이 글꼴로 직접 그린다.

만드는 파일(모두 커밋한다. CI는 이 스크립트를 돌리지 않는다):
- ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png : iOS 아이콘(밝은·다크·틴트 1024 세 장)
- android/app/src/main/res/mipmap-*/ic_launcher.png   : Android 옛 아이콘(RGB)
- android/app/src/main/res/mipmap-*/ic_launcher_foreground.png : Android 적응형 앞면(투명 바탕)
- store/icon-512.png, store/feature-graphic.png        : 스토어용(앱에는 안 들어감)

실행: python3 tool/make_icons.py   (Python 3 + Pillow, 네트워크 없음)
같은 Pillow 버전이면 다시 돌려도 같은 그림이 나온다.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
BOLD = ROOT / "assets/fonts/Inter-Bold.ttf"
REGULAR = ROOT / "assets/fonts/Inter-Regular.ttf"
INK = (0x1E, 0x1E, 0x1E, 255)  # DAY 아이콘과 같은 색(앱 안 글자색 GameColors.ink와 다름)
SUB = (0x6B, 0x6B, 0x6B, 255)  # GameColors.sub
WHITE = (255, 255, 255, 255)
BLACK = (0, 0, 0, 255)
CLEAR = (0, 0, 0, 0)

TEXT = "GAME"
# Inter 글꼴의 ascender 비율. Figma는 줄 높이 AUTO일 때 글자 상자 위에서 이만큼 내려와 기준선을 둔다.
ASCENDER = 0.96875
LINE_HEIGHT = 1.2109  # Inter AUTO 줄 높이

# Figma 07 앱 아이콘(1024 프레임): 글자 상자 (102.5, 312.5) 높이 339 → 글자 크기 280,
# 밑줄 (102.5, 655.5) 819x26.
FIGMA = dict(x=102.5, y=312.5, font=280, line_top=655.5, line_w=819, line_h=26)


def draw_wordmark(img, s, x, y, font_size, line_top, line_w, line_h, ink=INK):
    """Figma 좌표에 [s]배를 곱해 GAME + 밑줄을 그린다(글자는 밑줄 가운데에 맞춤)."""
    size = font_size * s
    font = ImageFont.truetype(str(BOLD), round(size))
    spacing = -0.03 * size  # 자간 -3%
    # 글자 사이 커닝을 살리려고 앞부분 길이로 각 글자 위치를 잡는다.
    xs = [font.getlength(TEXT[:i]) + i * spacing for i in range(len(TEXT))]
    center_x = (x + line_w / 2) * s
    baseline = y * s + size * ASCENDER

    def draw_text(target, dx):
        d = ImageDraw.Draw(target)
        for ch, cx in zip(TEXT, xs):
            d.text((cx + dx, baseline), ch, font=font, fill=ink, anchor="ls")

    # 글자를 따로 그린 뒤 실제 잉크 범위를 재서, 그 가운데를 밑줄 가운데에 맞춘다.
    probe = Image.new("RGBA", img.size, CLEAR)
    draw_text(probe, 0)
    ink_left, _, ink_right, _ = probe.getchannel("A").getbbox()
    layer = Image.new("RGBA", img.size, CLEAR)
    draw_text(layer, center_x - (ink_left + ink_right) / 2)
    ImageDraw.Draw(layer).rectangle(
        [x * s, line_top * s, (x + line_w) * s - 1, (line_top + line_h) * s - 1],
        fill=ink,
    )
    img.alpha_composite(layer)


def draw_scaled_centered(img, frame, width, ink=INK, dy=0):
    """Figma 묶음을 폭 [width](frame 단위)로 줄여, 눈에 보이는 모양(글자 위 ~ 밑줄 아래)이
    세로 가운데(+[dy] 픽셀) 오게 그린다."""
    k = width / FIGMA["line_w"]
    s = img.width / frame
    gap = (FIGMA["line_top"] - FIGMA["y"]) * k

    def draw(target, y):
        draw_wordmark(
            target,
            s,
            (frame - width) / 2,
            y,
            FIGMA["font"] * k,
            y + gap,
            width,
            FIGMA["line_h"] * k,
            ink=ink,
        )

    # 위쪽 여유를 두고 한 번 그려 눈에 보이는 범위를 잰 뒤, 가운데로 옮겨 다시 그린다.
    probe = Image.new("RGBA", img.size, CLEAR)
    draw(probe, 0)
    _, top, _, bottom = probe.getchannel("A").getbbox()
    target_top = (img.height - (bottom - top)) / 2 + dy
    draw(img, (target_top - top) / s)


def ios_icon(background=WHITE, ink=INK):
    """iOS 1024 그림: Figma 좌표 그대로."""
    icon = Image.new("RGBA", (1024, 1024), background)
    draw_wordmark(
        icon,
        1,
        FIGMA["x"],
        FIGMA["y"],
        FIGMA["font"],
        FIGMA["line_top"],
        FIGMA["line_w"],
        FIGMA["line_h"],
        ink=ink,
    )
    return icon


def save(img, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, optimize=True)


def main():
    master = ios_icon().convert("RGB")

    # iOS: Contents.json 의 파일 이름 그대로. 작은 크기는 Xcode가 1024에서 만든다.
    # 다크·틴트용이 없으면 iOS가 밝은 그림을 바꿔서 글자가 회색으로 흐려진다.
    ios = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    save(master, ios / "Icon-App-1024x1024@1x.png")
    save(ios_icon(CLEAR, WHITE), ios / "Icon-App-1024x1024-dark.png")
    save(ios_icon(BLACK, WHITE).convert("RGB"), ios / "Icon-App-1024x1024-tinted.png")

    res = ROOT / "android/app/src/main/res"
    densities = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
    # Android 옛 아이콘 48dp(RGB).
    for name, k in densities.items():
        px = round(48 * k)
        save(master.resize((px, px), Image.LANCZOS), res / f"mipmap-{name}/ic_launcher.png")

    # Android 적응형 앞면 108dp(투명 바탕). 432 프레임에서 묶음 폭 200(높이 약 74):
    # 가운데에서 가장 먼 모서리까지 약 107 < 안전 영역 반지름 132.
    big = Image.new("RGBA", (1728, 1728), CLEAR)
    draw_scaled_centered(big, 432, 200)
    for name, k in densities.items():
        px = round(108 * k)
        save(big.resize((px, px), Image.LANCZOS), res / f"mipmap-{name}/ic_launcher_foreground.png")

    # 스토어용.
    store = ROOT / "store"
    save(master.resize((512, 512), Image.LANCZOS), store / "icon-512.png")
    # Play 대표 그림 1024x500: 흰 바탕 + 로고(높이 약 40%) + 아래 "Make play easy".
    fg = Image.new("RGBA", (1024, 500), WHITE)
    logo = Image.new("RGBA", (1024, 500), CLEAR)
    # 묶음 높이(글자 위 ~ 밑줄 아래)가 약 200 이 되는 폭.
    draw_scaled_centered(logo, 1024, 540, dy=-36)
    fg.alpha_composite(logo)
    font = ImageFont.truetype(str(REGULAR), 36)
    _, top, _, bottom = logo.getchannel("A").getbbox()
    ImageDraw.Draw(fg).text((512, bottom + 40), "Make play easy", font=font, fill=SUB, anchor="mt")
    save(fg.convert("RGB"), store / "feature-graphic.png")


if __name__ == "__main__":
    main()
