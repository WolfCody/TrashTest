class Vec2 {
    F64 x;
    F64 y;
};

class Enemy {
    F64 x;
    F64 y;
    F64 hp;
    F64 speed;
    F64 slowWait;
    F64 dashWait;
    F64 dashTime;
    I64 kind;
    I64 elite;
    I64 eliteVariant;
    F64 elitePulseWait;
    I64 alive;
};

class BossState {
    F64 x;
    F64 y;
    F64 hp;
    F64 maxHp;
    F64 speed;
    F64 attackWait;
    F64 attackPeriod;
    F64 pulseRadius;
    F64 pulseLife;
    I64 type;
    I64 alive;
    I64 enraged;
    I64 pulseHit;
};

class Spark {
    F64 x;
    F64 y;
    F64 vx;
    F64 vy;
    F64 life;
    I64 damage;
    I64 weaponType;
    I64 pierce;
    I64 alive;
};

class Crystal {
    F64 x;
    F64 y;
    I64 alive;
};

class WeaponState {
    I64 level;
    F64 wait;
    I64 evolved;
};

class PassiveState {
    I64 level;
    F64 wait;
};

class Chest {
    F64 x;
    F64 y;
    I64 alive;
};

class Merchant {
    F64 x;
    F64 y;
    F64 life;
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
    F64 bossNextTime;
    F64 bossBannerWait;
    F64 merchantNextTime;
    F64 chestNextTime;
    F64 arcFlashWait;
    F64 flameFlashWait;
    F64 frostFlashWait;
    F64 meteorFlashWait;
    F64 meteorX;
    F64 meteorY;
    F64 chainFlashWait;
    F64 chestBannerWait;
    F64 shieldFlashWait;
    F64 musicWait;
    F64 pickupSoundWait;
    F64 comboWait;
    F64 comboBannerWait;
    F64 contractTarget;
    F64 contractProgress;
    F64 contractWait;
    F64 contractBannerWait;
    F64 achievementBannerWait;
    F64 damageTaken;
    F64 damageDealt;
    F64 eliteFlashWait;
    F64 eliteFlashX;
    F64 eliteFlashY;
    F64 runResultWait;
    F64 waveBannerWait;
    I64 runFinalized;
    I64 runRank;
    I64 runReward;
    I64 elitePulseCount;
    I64 pressureTier;
    I64 comboCount;
    I64 bestCombo;
    I64 eliteKills;
    I64 contractType;
    I64 contractStage;
    I64 contractComplete;
    I64 contractReward;
    I64 achievementMask;
    I64 achievementBannerId;
    I64 runScore;
    I64 crystalsCollected;
    I64 chestsOpened;
    I64 level;
    I64 damage;
    I64 kills;
    I64 coins;
    I64 bossesDefeated;
    I64 joyActive;
    I64 joyPointer;
    I64 levelUp;
    I64 dead;
    I64 bossBannerState;
    I64 merchantVisits;
    I64 shopOpen;
    I64 shopOffer0;
    I64 shopOffer1;
    I64 shopOffer2;
    I64 shopPrice0;
    I64 shopPrice1;
    I64 shopPrice2;
    I64 chestBannerState;
    I64 evolutionCount;
    I64 musicStep;
    I64 audioEnabled;
};