"""One-bit paths for the Throwing Wood opening mark.

Coordinates follow the 1200 by 600 web artwork (public/art/opening.png).
The eyes, crown and small spaces inside letters are cut for a 300 px mark.
Only pupils move in the launcher. All the frames share the same outline.
"""

# Draw the outline of the whole word first, then the white faces of the
# letters, so that adjacent outlines join without cutting into a letter.
THROWING = [
    "M218 155 Q216 122 244 117 L313 104 Q338 101 331 131 Q328 150 299 154 "
    "L281 273 Q278 294 251 298 Q235 300 239 274 L254 167 Q219 185 218 155Z",
    "M339 134 Q343 108 366 108 Q384 108 376 142 L370 172 L391 168 L398 128 "
    "Q402 100 425 100 Q442 101 436 134 L417 264 Q414 289 391 289 Q374 290 380 256 "
    "L387 211 L366 214 L357 271 Q354 293 332 293 Q314 294 319 264Z",
    "M448 126 Q452 95 491 95 C552 94 546 172 498 201 L525 247 Q535 267 512 277 "
    "Q500 282 490 266 L473 229 L468 263 Q465 288 441 288 Q424 287 430 254Z "
    "M477 138 L471 181 C500 173 507 127 477 138Z",
    "M595 91 C656 88 638 275 566 278 C502 281 527 94 595 91Z "
    "M589 137 C568 136 549 219 570 219 C591 218 608 136 589 137Z",
    "M639 113 Q639 87 656 87 Q679 85 676 123 L675 174 L701 101 Q709 83 721 83 "
    "Q735 83 734 109 L731 174 L757 102 Q764 80 785 82 Q801 84 792 113 L746 250 "
    "Q739 270 720 271 Q698 273 699 250 L700 187 L674 257 Q667 278 648 274 Q635 272 636 247Z",
    "M800 103 Q802 78 826 78 Q841 78 837 110 L819 245 Q816 269 791 269 Q774 269 780 238Z",
    "M845 100 Q849 75 870 76 Q887 76 892 104 L904 157 L914 90 Q917 69 937 70 "
    "Q953 71 947 103 L928 233 Q925 255 904 255 Q888 256 882 226 L870 171 L861 242 "
    "Q857 266 836 264 Q820 264 825 237Z",
    "M1050 120 Q1038 122 1034 110 C1018 70 961 214 1001 219 Q1020 221 1026 177 "
    "Q997 191 1000 157 Q1002 139 1024 137 L1054 133 C1082 127 1063 261 995 261 "
    "C907 262 947 57 1034 58 Q1066 58 1061 95 Q1059 113 1050 120Z",
]

WOOD = [
    "M255 365 Q250 340 264 328 L286 311 Q310 291 317 321 L329 411 L379 313 "
    "Q391 290 404 307 L414 322 Q419 330 415 362 L411 411 L456 316 Q468 291 484 308 "
    "L495 321 Q503 332 491 357 L422 504 Q411 527 394 527 L373 528 Q361 528 362 501 "
    "L366 429 L322 520 Q317 531 300 531 Q292 531 287 508Z",
    "M583 289 C680 287 635 539 542 538 C446 538 489 292 583 289Z "
    "M573 356 C544 357 510 470 540 469 C570 466 605 355 573 356Z",
    "M729 279 C834 278 798 539 690 539 C589 539 631 283 729 279Z "
    "M720 342 C682 343 653 476 690 474 C727 473 756 341 720 342Z",
    "M790 318 Q791 273 859 270 C996 256 953 531 813 536 Q772 538 778 493 L803 342 Q786 342 790 318Z "
    "M856 339 L836 481 C878 470 918 333 856 339Z",
]


def lettering():
    outline = ''.join(f'<path d="{d.split("Z")[0]}Z"/>' for d in THROWING + WOOD)
    paths = ''.join(f'<path d="{d}"/>' for d in THROWING + WOOD)
    return (f'<g fill="#000" stroke="#000" stroke-width="36">{outline}</g>'
            f'<g fill="#fff" fill-rule="evenodd" stroke="#000" stroke-width="9">{paths}</g>')


def king(glance):
    # The half-lids stay put. The pupils look up the pitch, then across.
    return f'''
    <g transform="translate(35 224) rotate(-10)" stroke="#000" stroke-width="15" fill="#fff">
      <path d="M0 0L-1 -101 26 -76 57 -128 90 -89 116 -122 145 -95 164 -127 190 -65 145 0Z"/>
      <path d="M0 -93L32 -53 62 -86 92 -51 118 -84 146 -55 168 -98M118 -84L128 0" fill="none" stroke-width="11"/>
      <path d="M0 0L133 0 187 -33 202 283 150 318 4 320Z"/>
      <path d="M133 0L150 318M133 0L187 -33" fill="none"/>
      <path d="M145 313L198 280 184 -20 145 4Z" fill="#000" stroke="none"/>
      <path d="M15 36 Q31 18 55 32 M82 32 Q105 22 119 35 M48 129 L99 127" stroke-width="10"/>
      <g stroke-width="8">
        <path d="M11 66H61 C60 112 11 112 11 66Z M76 66H125 C125 112 76 112 76 66Z"/>
        <g stroke="none" fill="#000" transform="translate({glance * 20} 0)">
          <ellipse cx="26" cy="80" rx="10" ry="13"/><ellipse cx="91" cy="80" rx="10" ry="13"/>
        </g>
      </g>
      <path d="M58 258L77 229 98 258 77 287Z" fill="#000" stroke="none"/>
    </g>'''


def kubb(x, y, height, glance):
    return f'''
    <g transform="translate({x} {y}) rotate(6)" stroke="#000" stroke-width="12" fill="#fff">
      <path d="M0 0L24 -27H107L103 {height-35} 82 {height}H0Z"/>
      <path d="M0 0H82L107 -27M82 0V{height}" fill="none" stroke-width="9"/>
      <path d="M9 26 Q16 13 30 24 M51 24 Q60 12 72 25 M33 97H51" stroke-width="8"/>
      <g stroke-width="6">
        <ellipse cx="21" cy="56" rx="17" ry="22"/><ellipse cx="61" cy="56" rx="17" ry="22"/>
      </g>
      <g fill="#000" stroke="none" transform="translate({-glance * 8} 0)">
        <ellipse cx="21" cy="56" rx="8" ry="11"/><ellipse cx="61" cy="56" rx="8" ry="11"/>
      </g>
    </g>'''


# First the nearer kubb looks left, then its neighbor, then the king answers.
LOOKS = [(0, 0, 0), (1, 0, 0), (1, 1, 0), (1, 1, 1)]


def mark(x, y, scale, frame=0):
    near, far, king_look = LOOKS[frame]
    return (f'<g transform="translate({x} {y}) scale({scale})" stroke-linejoin="round" stroke-linecap="round">'
            + kubb(1065, 307, 205, far) + kubb(973, 333, 183, near)
            + lettering() + king(king_look) + '</g>')


# Pixel-sized cut for the launcher grid. No lettering at 32 px.
ICON = """
<g fill="#fff">
  <path d="M2 12V3L9 8 15 1 22 8 29 2V12Z M3 14H28V31H3Z"/>
  <path d="M5 17L10 15 14 16V18L10 17 5 19Z M17 16L22 15 26 17V19L22 17 17 18Z
    M5 21H14V23C14 30 5 30 5 23Z M17 21H26V23C26 30 17 30 17 23Z" fill="#000"/>
  <path d="M10 23H13V26H10Z M22 23H25V26H22Z"/>
</g>
"""
