F64 Clamp(F64 value, F64 low, F64 high) {
    if (value < low) return low;
    if (value > high) return high;
    return value;
}

F64 DistanceSquared(F64 ax, F64 ay, F64 bx, F64 by) {
    F64 dx = bx - ax;
    F64 dy = by - ay;
    return dx * dx + dy * dy;
}

F64 Random01(I64 salt) {
    I64 seed = salt * 1103515245 + 12345;
    seed = seed & 2147483647;
    /* Floating divisor promotes seed to F64 without an explicit cast. */
    return seed / 2147483647.0;
}

I64 GlyphRow(U8 c, I64 row);

U0 DrawText(U8 *text, F64 x, F64 y, F64 scale, U8 r, U8 g, U8 b) {
    I64 index = 0;
    while (text[index] != 0) {
        U8 character = text[index];
        I64 row = 0;
        while (row < 5) {
            I64 bits = GlyphRow(character, row);
            I64 column = 0;
            while (column < 3) {
                if ((bits & (1 << (2 - column))) != 0) {
                    PlatformRect(x + column * scale, y + row * scale, scale, scale, r, g, b, 255);
                }
                column++;
            }
            row++;
        }
        x += scale * 4.0;
        index++;
    }
}

U0 DrawInt(I64 number, F64 x, F64 y, F64 scale, U8 r, U8 g, U8 b) {
    U8 digits[20];
    I64 count = 0;
    I64 value = number;
    if (value < 0) value = -value;
    if (value == 0) {
        digits[count] = 48;
        count++;
    }
    while (value > 0 && count < 18) {
        digits[count] = (U8)(48 + value % 10);
        value = value / 10;
        count++;
    }
    if (number < 0 && count < 19) {
        digits[count] = 45;
        count++;
    }
    while (count > 0) {
        count--;
        U8 one[2];
        one[0] = digits[count];
        one[1] = 0;
        DrawText(one, x, y, scale, r, g, b);
        x += scale * 4.0;
    }
}

I64 GlyphRow(U8 c, I64 row) {
    if (c >= 97 && c <= 122) c = c - 32;
    if (c == 65) {
        if (row == 0) return 2; if (row == 1) return 5; if (row == 2) return 7; if (row == 3) return 5; return 5;
    }
    if (c == 66) {
        if (row == 0) return 6; if (row == 1) return 5; if (row == 2) return 6; if (row == 3) return 5; return 6;
    }
    if (c == 67) {
        if (row == 0) return 3; if (row == 1) return 4; if (row == 2) return 4; if (row == 3) return 4; return 3;
    }
    if (c == 68) {
        if (row == 0) return 6; if (row == 1) return 5; if (row == 2) return 5; if (row == 3) return 5; return 6;
    }
    if (c == 69) {
        if (row == 0) return 7; if (row == 1) return 4; if (row == 2) return 6; if (row == 3) return 4; return 7;
    }
    if (c == 70) {
        if (row == 0) return 7; if (row == 1) return 4; if (row == 2) return 6; if (row == 3) return 4; return 4;
    }
    if (c == 71) {
        if (row == 0) return 3; if (row == 1) return 4; if (row == 2) return 5; if (row == 3) return 5; return 3;
    }
    if (c == 72) {
        if (row == 0) return 5; if (row == 1) return 5; if (row == 2) return 7; if (row == 3) return 5; return 5;
    }
    if (c == 73) {
        if (row == 0) return 7; if (row == 1) return 2; if (row == 2) return 2; if (row == 3) return 2; return 7;
    }
    if (c == 74) {
        if (row == 0) return 1; if (row == 1) return 1; if (row == 2) return 1; if (row == 3) return 5; return 2;
    }
    if (c == 75) {
        if (row == 0) return 5; if (row == 1) return 5; if (row == 2) return 6; if (row == 3) return 5; return 5;
    }
    if (c == 76) {
        if (row == 0) return 4; if (row == 1) return 4; if (row == 2) return 4; if (row == 3) return 4; return 7;
    }
    if (c == 77) {
        if (row == 0) return 5; if (row == 1) return 7; if (row == 2) return 7; if (row == 3) return 5; return 5;
    }
    if (c == 78) {
        if (row == 0) return 5; if (row == 1) return 7; if (row == 2) return 7; if (row == 3) return 7; return 5;
    }
    if (c == 79) {
        if (row == 0) return 2; if (row == 1) return 5; if (row == 2) return 5; if (row == 3) return 5; return 2;
    }
    if (c == 80) {
        if (row == 0) return 6; if (row == 1) return 5; if (row == 2) return 6; if (row == 3) return 4; return 4;
    }
    if (c == 81) {
        if (row == 0) return 2; if (row == 1) return 5; if (row == 2) return 5; if (row == 3) return 3; return 1;
    }
    if (c == 82) {
        if (row == 0) return 6; if (row == 1) return 5; if (row == 2) return 6; if (row == 3) return 5; return 5;
    }
    if (c == 83) {
        if (row == 0) return 3; if (row == 1) return 4; if (row == 2) return 2; if (row == 3) return 1; return 6;
    }
    if (c == 84) {
        if (row == 0) return 7; if (row == 1) return 2; if (row == 2) return 2; if (row == 3) return 2; return 2;
    }
    if (c == 85) {
        if (row == 0) return 5; if (row == 1) return 5; if (row == 2) return 5; if (row == 3) return 5; return 7;
    }
    if (c == 86) {
        if (row == 0) return 5; if (row == 1) return 5; if (row == 2) return 5; if (row == 3) return 5; return 2;
    }
    if (c == 87) {
        if (row == 0) return 5; if (row == 1) return 5; if (row == 2) return 7; if (row == 3) return 7; return 5;
    }
    if (c == 88) {
        if (row == 0) return 5; if (row == 1) return 5; if (row == 2) return 2; if (row == 3) return 5; return 5;
    }
    if (c == 89) {
        if (row == 0) return 5; if (row == 1) return 5; if (row == 2) return 2; if (row == 3) return 2; return 2;
    }
    if (c == 90) {
        if (row == 0) return 7; if (row == 1) return 1; if (row == 2) return 2; if (row == 3) return 4; return 7;
    }
    if (c == 48) {
        if (row == 0) return 7; if (row == 1) return 5; if (row == 2) return 5; if (row == 3) return 5; return 7;
    }
    if (c == 49) {
        if (row == 0) return 2; if (row == 1) return 6; if (row == 2) return 2; if (row == 3) return 2; return 7;
    }
    if (c == 50) {
        if (row == 0) return 6; if (row == 1) return 1; if (row == 2) return 7; if (row == 3) return 4; return 7;
    }
    if (c == 51) {
        if (row == 0) return 6; if (row == 1) return 1; if (row == 2) return 3; if (row == 3) return 1; return 6;
    }
    if (c == 52) {
        if (row == 0) return 5; if (row == 1) return 5; if (row == 2) return 7; if (row == 3) return 1; return 1;
    }
    if (c == 53) {
        if (row == 0) return 7; if (row == 1) return 4; if (row == 2) return 6; if (row == 3) return 1; return 6;
    }
    if (c == 54) {
        if (row == 0) return 3; if (row == 1) return 4; if (row == 2) return 7; if (row == 3) return 5; return 7;
    }
    if (c == 55) {
        if (row == 0) return 7; if (row == 1) return 1; if (row == 2) return 2; if (row == 3) return 2; return 2;
    }
    if (c == 56) {
        if (row == 0) return 7; if (row == 1) return 5; if (row == 2) return 7; if (row == 3) return 5; return 7;
    }
    if (c == 57) {
        if (row == 0) return 7; if (row == 1) return 5; if (row == 2) return 7; if (row == 3) return 1; return 6;
    }
    if (c == 58) {
        if (row == 1 || row == 3) return 2;
        return 0;
    }
    if (c == 45) {
        if (row == 2) return 7;
        return 0;
    }
    if (c == 47) {
        if (row == 0) return 1; if (row == 1) return 1; if (row == 2) return 2; if (row == 3) return 4; return 4;
    }
    return 0;
}