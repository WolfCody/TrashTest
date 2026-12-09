class Vec2 {
    F64 x;
    F64 y;
};

class Enemy {
    F64 x;
    F64 y;
    F64 hp;
    F64 speed;
    I64 alive;
};

class Spark {
    F64 x;
    F64 y;
    F64 vx;
    F64 vy;
    F64 life;
    I64 alive;
};

class Crystal {
    F64 x;
    F64 y;
    I64 alive;
};

class GameState {
    Vec2 player;
    F64 hp;
    F64 maxHp;
    F64 xp;
    F64 xpNeed;
    F64 elapsed;
    F64 spawnWait;
    F64 attackWait;
    F64 hitWait;
    F64 moveSpeed;
    F64 attackPeriod;
    F64 joyBaseX;
    F64 joyBaseY;
    F64 joyX;
    F64 joyY;
    F64 screenW;
    F64 screenH;
    I64 level;
    I64 damage;
    I64 kills;
    I64 joyActive;
    I64 joyPointer;
    I64 levelUp;
    I64 dead;
};

