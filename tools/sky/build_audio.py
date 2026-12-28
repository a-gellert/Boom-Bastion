#!/usr/bin/env python3
"""Собирает звук игры из скачанных записей CC0.

    python -I -B tools/build_audio.py <папка с записями> [имя ...]

Пишет: Smash Arena/art/audio/<имя>.ogg и <имя>.sound, CREDITS.md, Smash Arena/app/audio.go,
Smash Arena/src/data/gen/sounds.lua.

В папке с записями — по каталогу на запись (имя = slug на OpenGameArt или fs_<номер> на freesound).
Внутри каталога — скачанные файлы (zip распакованы в x/) и _meta.json: {"url", "author", "lic", "title"}.
Нужны только Python и ffmpeg. Содержимое записей только читается.
"""
import array, concurrent.futures as cf, json, math, os, re, subprocess, sys, tempfile, wave

GAME = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Smash Arena"))
OUT = os.path.join(GAME, "art", "audio")
SRC = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else ""
SR = 32000          # звуки и атмосфера: моно 32 кГц
MSR = 44100         # музыка: стерео 44.1 кГц
PEAK_SFX, PEAK_MUS, PEAK_AMB = -1.5, -2.0, -3.0
MUSIC_LUFS, AMB_LUFS = -15.0, -21.0
MUSIC_RATE = "80k"


# ---------- короткие имена файлов ----------
def B(n): return "100-cc0-sfx/x/%s.ogg" % n
def B2(n): return "100-cc0-sfx-2/x/sfx100v2_%s.ogg" % n
def MW(n): return "100-cc0-metal-and-wood-sfx/x/%s.ogg" % n
def WAT(n): return "40-cc0-water-splash-slime-sfx/x/%s.ogg" % n
def HIT(n): return "75-cc0-breaking-falling-hit-sfx/x/bfh1_%s.ogg" % n
def DIG(n): return "63-digital-sound-effects-lasers-phasers-space-etc/x/%s.mp3" % n
def BANG(n): return "25-cc0-bang-firework-sfx/x/%s.ogg" % n
def MUD(n): return "25-cc0-mud-sfx/x/mud_%s.ogg" % n
def LP(n): return "30-cc0-sfx-loops/x/%s.ogg" % n
def UI(n): return "ui-sound-effects-button-clicks-user-feedback-notifications/x/ui_wav/%s.wav" % n
def KI(n): return "interface-sounds/x/Audio/%s.ogg" % n
def JG(k, n): return "85-short-music-jingles/x/OGG/jingles_%s/jingles_%s%02d.ogg" % (k, k, n)
def FS(i): return "fs_%d/a.mp3" % i
def MAG(n): return "magic-spell-sfx/%s.ogg" % n
def RPG(n): return "rpg-sound-pack/x/RPG Sound Pack/%s.wav" % n
def MECH(n): return "mechanical-sounds/%s.wav" % n
def SW(n): return "swishes-sound-pack/x/swishes/swish-%d.wav" % n
def ICE(n): return "ice-breakingshattering/x/IceShatters/LedasLuzta%s.ogg" % n


DING, CHIMES = UI("Ding"), UI("chimes")
SPARK = "electricity-sound-effects-0/continuousspark.wav"
ZAP = "electricity-sound-effects-0/spark.wav"
BOING, BOING2 = "boings/bung_01.mp3", "boings/bing_02.mp3"
BUBBLE = "bubble-sound-effects/bubbles-single2.wav"
BUBBLES = "bubble-sound-effects/bubbles-loop1-amp.wav"
WHISTLE = FS(497093)
FLAME = FS(813328)
WIND = "wind-whoosh-loop/wind woosh loop.ogg"
BOW = FS(384918)


def L(f, speed=1.0, vol=1.0, at=0, flt="", ss=None, dur=None, fade=None):
    """Слой: файл, скорость, громкость (после выравнивания пика), задержка мс, фильтр, начало и длина в источнике."""
    return dict(f=f, speed=speed, vol=vol, at=at, flt=flt, ss=ss, dur=dur, fade=fade)


def T(f0, f1, dur, vol=1.0, at=0):
    """Низкий удар, синтезируется здесь же: синус с падающей частотой."""
    return dict(f=None, thump=(f0, f1, dur), vol=vol, at=at)


# имя: (длина, с; слои)
S = {
    # ---------- бой ----------
    "launch": (0.34, [L(SW(9), 1.15, 1.0), L(MW("wood_hit_04"), 1.2, 0.8, dur=0.12), L(SW(3), 0.9, 0.4)]),
    "smash": (0.9, [L(SW(9), 0.6, 0.8), L(FLAME, 1.3, 0.55, flt="lowpass=f=3500,afade=t=in:d=0.08", ss=4.0, dur=0.6, fade=0.4),
                    L(BANG("cannon_02"), 0.85, 0.75, flt="lowpass=f=1800", dur=0.6), T(110, 42, 0.5, 0.8), L(MW("wood_hit_02"), 0.85, 0.5)]),
    "hit": (0.26, [L(HIT("hit_02"), 1.05, 1.0, flt="lowpass=f=4500"), L(MW("wood_hit_02"), 1.1, 0.55), T(190, 80, 0.12, 0.55), L(B("plop_01"), 0.9, 0.3)]),
    "hit_big": (0.65, [L(B("slam_04"), 0.85, 1.0), L(MW("wood_cracking_01"), 1.0, 0.65, dur=0.3), T(130, 40, 0.45, 1.0), L(HIT("hit_05"), 0.75, 0.8)]),
    "combo": (0.38, [L(DING, 1.0, 1.0), L(DING, 1.5, 0.7, 55), L(KI("pluck_001"), 1.2, 0.5)]),
    "burn": (0.45, [L(FLAME, 1.4, 1.0, flt="highpass=f=300,lowpass=f=4500", ss=7.0, dur=0.42, fade=0.25), L(SW(3), 0.6, 0.5, flt="lowpass=f=2500")]),
    "boom": (1.0, [L(BANG("bang_03"), 0.8, 1.0, flt="lowpass=f=3500"), L(B("slam_02"), 0.7, 0.65), T(100, 36, 0.7, 0.8), L(BOING, 0.55, 0.35)]),
    "saw": (0.42, [L(LP("saw"), 1.15, 0.9, flt="highpass=f=250,lowpass=f=5000,afade=t=in:d=0.01", dur=0.38, fade=0.15), L(HIT("metal_hit_04"), 1.3, 0.55)]),
    "block": (0.45, [L(HIT("metal_hit_01"), 0.95, 1.0, flt="lowpass=f=5000"), L(MW("wood_hit_05"), 0.9, 0.6), T(150, 80, 0.12, 0.5)]),
    "shield_break": (0.7, [L(HIT("glass_breaking_02"), 1.0, 1.0, flt="lowpass=f=7000"), L(KI("glass_002"), 0.8, 0.6), L(DIG("phaserDown2"), 1.3, 0.25, 40, dur=0.35)]),
    "shield": (0.7, [L(BUBBLE, 0.75, 0.9), L(MAG("magical_6_0"), 1.3, 0.65, 30, dur=0.65, fade=0.3), L(DIG("phaserUp2"), 0.8, 0.25)]),
    "heal": (0.95, [L(DING, 0.75, 0.6), L(DING, 0.945, 0.6, 90), L(DING, 1.125, 0.7, 180), L(MAG("magical_5"), 1.0, 0.65, 40, dur=0.85, fade=0.4)]),
    "wall": (0.22, [L(MW("wood_hit_05"), 0.85, 1.0), L(HIT("rock_hit_01"), 1.1, 0.45, flt="lowpass=f=3000"), T(150, 90, 0.08, 0.4)]),
    "jelly": (0.5, [L(B("spring_03"), 0.85, 0.6, flt="lowpass=f=3500,vibrato=f=11:d=0.6"), L(BOING2, 0.8, 0.9, flt="vibrato=f=9:d=0.5"), L(WAT("slime_02"), 1.0, 0.45)]),
    "bump": (0.42, [L(BOING, 1.2, 1.0), L(B("bell_01"), 1.6, 0.4, dur=0.35, fade=0.25), L(KI("drop_002"), 0.8, 0.4)]),
    "assist": (0.55, [L(B("plop_01"), 1.3, 0.7), L(DING, 0.99, 0.9, 30), L(DING, 1.32, 1.0, 140)]),
    "ko": (0.85, [L(HIT("hit_07"), 0.85, 1.0), L(MW("wood_cracking_03"), 1.1, 0.5, dur=0.2), T(140, 45, 0.25, 0.8),
                  L(WHISTLE, 1.35, 0.5, 90, dur=0.55, fade=0.2), L(B("plop_02"), 0.8, 0.6, 610)]),
    "final": (1.6, [T(120, 30, 1.2, 1.0), L(B("slam_04"), 0.6, 0.9, flt="aecho=0.8:0.7:90|170|290:0.45|0.3|0.2"),
                    L(BANG("cannon_01"), 0.7, 0.7, flt="lowpass=f=1600,aecho=0.8:0.6:140|330:0.4|0.25"),
                    L(B("gong_01"), 0.8, 0.4, 20, dur=1.5, fade=0.9), L(HIT("rock_breaking_01"), 0.8, 0.35, 60, flt="lowpass=f=3000")]),
    "freeze": (0.95, [L("freeze-spell-0/freeze.wav", 1.4, 0.8, dur=0.9, fade=0.35), L(ICE("4"), 1.1, 0.7, 60), L(KI("glass_005"), 1.2, 0.35, 200)]),
    "magic": (0.75, [L(MAG("magical_3"), 1.25, 0.9, dur=0.7, fade=0.35), L(DIG("phaserUp4"), 1.2, 0.3, dur=0.3), L(DING, 2.0, 0.25, 180)]),
    "quake": (1.1, [T(90, 30, 0.8, 1.0), L(B("slam_02"), 0.6, 0.9, flt="lowpass=f=2000"), L(HIT("rock_breaking_02"), 0.75, 0.7, 40, flt="lowpass=f=3500"),
                    L(HIT("rock_falling_03"), 0.8, 0.45, 250)]),
    "bloom": (0.9, [L(MAG("magical_1_0"), 1.3, 0.75, dur=0.85, fade=0.4), L(B("plop_01"), 1.1, 0.6), L(B("plop_02"), 1.4, 0.55, 110),
                    L(B("plop_01"), 1.8, 0.5, 210), L(KI("pluck_002"), 1.3, 0.4, 310)]),
    "magnet": (0.65, [L(DIG("phaserUp5"), 0.75, 0.7, flt="vibrato=f=14:d=0.5"), L(SPARK, 0.65, 0.5), L(SPARK, 0.8, 0.45, 200), L(SPARK, 1.0, 0.4, 370)]),
    "bow": (0.38, [L(BOW, 1.0, 1.0), L(SW(7), 1.6, 0.45, 40), L(KI("pluck_001"), 0.6, 0.4)]),
    "cannon": (0.85, [L(BANG("cannon_03"), 0.95, 1.0, flt="lowpass=f=3000"), T(110, 40, 0.4, 0.75), L(MW("wood_slam_01"), 0.9, 0.35)]),
    "shot": (0.3, [L(BANG("shot_02"), 1.25, 0.8, flt="lowpass=f=3500", dur=0.25), L(B("plop_01"), 0.8, 0.7), T(180, 90, 0.08, 0.4)]),
    "zap": (0.4, [L(ZAP, 1.0, 0.9, flt="lowpass=f=6500"), L(DIG("zap1"), 0.9, 0.5, dur=0.3), L(SPARK, 1.2, 0.5, dur=0.3)]),
    "ice": (0.22, [L(KI("glass_001"), 1.2, 0.8), L(ICE("2"), 1.5, 0.8, dur=0.18)]),
    "crumbs": (0.36, [L(RPG("NPC/beetle/bite-small"), 0.9, 1.0), L(MW("wood_cracking_02"), 1.4, 0.4, 50, flt="lowpass=f=4000", dur=0.18),
                      L(RPG("NPC/beetle/bite-small2"), 0.8, 0.8, 140)]),
    "ice_break": (0.8, [L(ICE(""), 1.0, 1.0), L(HIT("glass_breaking_04"), 0.85, 0.55), T(140, 60, 0.15, 0.55)]),
    "portal": (0.65, [L(SW(9), 0.6, 0.7, flt="areverse"), L(DIG("phaseJump3"), 0.85, 0.6), L(MAG("magical_6_0"), 1.7, 0.45, 60, dur=0.55, fade=0.3), L(SW(7), 0.7, 0.6, 200)]),
    "fall": (0.95, [L(WHISTLE, 0.95, 1.0, dur=0.9, fade=0.3), L(SW(3), 0.5, 0.25)]),
    "fire": (1.1, [L(FLAME, 0.85, 1.0, flt="lowpass=f=4000,afade=t=in:d=0.12", ss=12.0, dur=1.05, fade=0.4),
                   L(WIND, 1.5, 0.75, flt="lowpass=f=1500,afade=t=in:d=0.15", ss=2.5, dur=1.0, fade=0.4),
                   L(SW(9), 0.45, 0.5), L(RPG("NPC/giant/giant2"), 0.8, 0.3, flt="lowpass=f=1200", dur=0.8, fade=0.3)]),
    "thunder": (1.5, [L(B2("thunder_01"), 1.0, 1.0, flt="lowpass=f=6000", dur=1.45, fade=0.7), L(ZAP, 0.7, 0.55, dur=0.25), T(100, 35, 0.6, 0.6)]),
    "blade": (0.34, [L(RPG("battle/sword-unsheathe2"), 1.4, 0.9, dur=0.22), L(MECH("lightclunk1"), 1.2, 0.8, 90), L(HIT("metal_hit_05"), 1.4, 0.45, 90)]),
    "turn": (0.4, [L(KI("tick_002"), 0.9, 0.7), L(DING, 1.19, 0.8, 50)]),
    "again": (0.65, [L(KI("tick_002"), 1.0, 0.7), L(KI("tick_002"), 1.15, 0.7, 65), L(KI("tick_002"), 1.3, 0.7, 125),
                     L(DING, 1.125, 0.8, 190), L(DING, 1.5, 0.9, 310)]),
    "spawn": (0.4, [L(B("plop_02"), 0.9, 1.0), L(DIG("phaserUp1"), 1.4, 0.35, dur=0.2), L(DING, 2.0, 0.3, 90)]),
    "cast": (0.5, [L(RPG("battle/spell"), 1.2, 0.8, dur=0.45, fade=0.2), L(SW(3), 0.8, 0.5), L(DIG("phaserUp2"), 1.1, 0.3, dur=0.25)]),
    "coin": (0.28, [L(DING, 1.6, 0.9), L(RPG("inventory/coin3"), 1.3, 0.5, dur=0.15)]),
    "charge": (0.42, [L(DIG("phaserUp6"), 0.9, 0.85, flt="lowpass=f=5000", dur=0.42, fade=0.06), L(SPARK, 1.3, 0.3, 120, dur=0.28),
                      L(WIND, 2.0, 0.5, flt="afade=t=in:d=0.3", ss=2.5, dur=0.4, fade=0.05)]),
    "luck": (0.42, [L(KI("pluck_001"), 1.0, 0.9, dur=0.1), L(KI("pluck_001"), 1.26, 0.9, 60, dur=0.1), L(KI("pluck_001"), 1.5, 0.9, 120, dur=0.1),
                    L(KI("pluck_001"), 1.26, 0.9, 180, dur=0.1), L(DING, 1.5, 0.8, 240)]),
    "pop": (0.18, [L(B("plop_01"), 1.25, 1.0), L(KI("drop_002"), 1.0, 0.45)]),
    "knock": (0.22, [L(MW("wood_hit_04"), 1.05, 1.0), L(MW("wood_hit_02"), 1.35, 0.7, 25)]),
    "reborn": (1.25, [L(FLAME, 1.2, 0.5, flt="lowpass=f=3500,afade=t=in:d=0.25", ss=20.0, dur=0.9, fade=0.5), L(SW(9), 0.5, 0.6, flt="areverse"),
                      L(MAG("magical_1_0"), 1.1, 0.65, 100, dur=1.1, fade=0.5), L(DING, 0.75, 0.6, 150), L(DING, 0.945, 0.6, 270),
                      L(DING, 1.125, 0.65, 390), L(DING, 1.5, 0.8, 510)]),
    "land": (0.34, [T(120, 55, 0.18, 0.9), L(B2("hit_01"), 0.75, 1.0, flt="lowpass=f=1800"), L(RPG("inventory/cloth-heavy"), 1.0, 0.35, dur=0.3)]),
    "aim": (0.14, [L(MW("wood_squeak_01"), 1.6, 0.35, dur=0.12), L(KI("tick_001"), 0.8, 1.0)]),
    # ---------- меню ----------
    "click": (0.08, [L(KI("click_001"), 1.0, 1.0)]),
    "back": (0.16, [L(KI("back_001"), 1.0, 1.0)]),
    "deny": (0.3, [L(KI("error_004"), 0.85, 1.0, flt="lowpass=f=4000")]),
    "page": (0.3, [L(B("paper_01"), 1.2, 0.6, flt="highpass=f=300,lowpass=f=5000", dur=0.25), L(SW(3), 1.0, 0.8, flt="lowpass=f=4500")]),
    "take": (0.55, [L(B("plop_02"), 1.2, 0.8), L(DING, 1.125, 0.8, 50), L(DING, 1.5, 0.9, 130), L(RPG("inventory/coin2"), 1.2, 0.3, dur=0.3)]),
    "coins": (0.9, [L(RPG("inventory/coin"), 1.0, 0.7), L(RPG("inventory/coin2"), 1.1, 0.8, 120), L(RPG("inventory/coin3"), 1.2, 0.8, 240),
                    L(RPG("inventory/coin2"), 1.35, 0.7, 370), L(DING, 1.6, 0.35, 100), L(DING, 1.9, 0.35, 280), L(RPG("inventory/coin3"), 1.0, 0.6, 500)]),
    "gems": (0.85, [L(KI("glass_001"), 1.0, 0.8), L(KI("glass_002"), 1.25, 0.7, 90), L(KI("glass_005"), 1.4, 0.7, 180), L(DING, 2.0, 0.45, 100),
                    L(DING, 2.4, 0.4, 270), L(KI("glass_001"), 1.6, 0.6, 330), L(MAG("magical_5"), 1.7, 0.35, 60, dur=0.7, fade=0.4)]),
    "chest": (1.15, [L(MW("lock_open_01"), 1.0, 0.7, dur=0.25), L(B("wooded_box_open"), 0.9, 0.9, 120, dur=0.6), L(MW("wood_squeak_02"), 1.2, 0.25, 150, dur=0.3),
                     L(MAG("magical_3"), 1.0, 0.8, 350, dur=0.8, fade=0.45), L(BANG("cannon_01"), 1.2, 0.3, 340, flt="lowpass=f=1500", dur=0.4), L(DING, 1.5, 0.4, 400)]),
    "card1": (0.26, [L(SW(3), 1.15, 1.0), L(B("paper_02"), 1.3, 0.35, flt="highpass=f=500", dur=0.18)]),
    "card2": (0.5, [L(SW(3), 1.0, 1.0), L(DING, 1.125, 0.55, 80), L(B("paper_02"), 1.2, 0.3, flt="highpass=f=500", dur=0.18)]),
    "card3": (0.8, [L(SW(9), 0.9, 0.9), L(DING, 1.0, 0.7, 90), L(DING, 1.26, 0.7, 170), L(DING, 1.5, 0.75, 250), L(MAG("magical_5"), 1.3, 0.55, 90, dur=0.65, fade=0.35)]),
    "card4": (1.5, [L(SW(9), 0.7, 0.9), T(100, 45, 0.4, 0.5, 90), L(MAG("magical_3"), 1.0, 0.75, 100), L(CHIMES, 1.0, 0.5, 150, dur=1.2, fade=0.5),
                    L(DING, 1.0, 0.65, 100), L(DING, 1.26, 0.65, 180), L(DING, 1.5, 0.65, 260), L(DING, 2.0, 0.8, 360), L(MAG("magical_5"), 1.5, 0.4, 500)]),
    "new_hero": (1.9, [L(JG("STEEL", 2), 1.19, 1.0), L(JG("SAX", 7), 1.19, 0.55, 150, dur=1.5, fade=0.4),
                       L(MAG("magical_5"), 1.1, 0.45, 300), L(BANG("cannon_01"), 1.3, 0.2, flt="lowpass=f=1500", dur=0.4), L(DING, 1.5, 0.35, 700)]),
    "upgrade": (0.85, [L(DIG("powerUp2"), 1.0, 0.45, flt="lowpass=f=4500", dur=0.45), L(DING, 0.75, 0.6), L(DING, 1.0, 0.65, 100), L(DING, 1.26, 0.7, 200),
                       L(DING, 1.5, 0.8, 300), L(MAG("magical_5"), 1.3, 0.55, 300, dur=0.55, fade=0.3)]),
    "buy": (0.75, [L(RPG("inventory/coin2"), 1.0, 1.0), L(DING, 1.125, 0.6, 130), L(DING, 1.5, 0.65, 220), L(MECH("lightclunk2"), 1.1, 0.4)]),
    "win": (3.2, [L(JG("SAX", 2), 1.0, 0.85), L(JG("SAX", 7), 1.19, 0.75, 800), L(JG("STEEL", 2), 1.0, 0.85, 800), L(JG("STEEL", 10), 1.335, 0.8, 1750),
                  L(CHIMES, 1.0, 0.25, 1750, dur=1.4, fade=0.7)]),
    "lose": (2.1, [L(JG("PIZZA", 1), 0.9, 1.0, flt="lowpass=f=4000"), L(JG("SAX", 7), 0.75, 0.55, 700, flt="lowpass=f=3000", dur=1.3, fade=0.5)]),
}

# перегруз с мягким ограничением: делает плотнее звуки из одного резкого щелчка
DRIVE = {"hit": 1.8, "hit_big": 2.0, "boom": 1.9, "cannon": 1.6, "quake": 1.7, "final": 1.6, "smash": 1.5, "wall": 1.5, "knock": 1.5,
         "land": 1.4, "ko": 1.6, "crumbs": 1.6, "block": 1.4, "pop": 1.5}

# атмосфера: файл, начало, длина петли, перехлёст, фильтр, выравнивание громкости (0..1)
AMB = {
    "amb_wind": (FS(841982), 2.0, 11.0, 1.5, "highpass=f=80,lowpass=f=4000", 0.3),
    "amb_fire": (FLAME, 3.0, 10.0, 1.0, "highpass=f=60,lowpass=f=7000", 0.2),
    "amb_forest": (FS(235958), 1.0, 12.0, 1.5, "highpass=f=500", 0.0),
    "amb_space": (FS(370117), 4.0, 11.0, 2.0, "lowpass=f=2500", 0.4),
}

# музыка: файл, начало (с), длина петли (с; None — файл целиком, он уже петля)
MUSIC = {
    "music_menu": ("flowerbed-fields-loop/flowerbed_fields.ogg", 0, 24 * 105.931 / 32),
    "music_battle": ("determined-pursuit-epic-orchestra-loop/determined_pursuit_loop.wav", 24, 72.0),
    "music_dark": ("boss-battle-music/Juhani Junkala - Epic Boss Battle [Seamlessly Looping].wav", 0, 48 * 240 / 140),
    "music_neon": ("neon-sign-circuit/neon_sign_circuit_bpm145_0.ogg", 0, None),
}
TITLES = {  # названия для CREDITS
    "flowerbed-fields-loop": "Flowerbed Fields (петля)", "determined-pursuit-epic-orchestra-loop": "Determined Pursuit (петля)",
    "boss-battle-music": "Epic Boss Battle", "neon-sign-circuit": "Neon Sign Circuit",
}


def run(args):
    r = subprocess.run(args, capture_output=True)
    if r.returncode:
        raise SystemExit(" ".join(args) + "\n" + r.stderr.decode("utf-8", "replace"))
    return r


def decode(path, sr, ch, filters="", ss=None, dur=None):
    a = ["ffmpeg", "-v", "error"] + (["-ss", str(ss)] if ss is not None else []) + (["-t", str(dur)] if dur else [])
    a += ["-i", path, "-vn"] + (["-af", filters] if filters else []) + ["-ac", str(ch), "-ar", str(sr), "-f", "f32le", "-"]
    x = array.array("f")
    x.frombytes(run(a).stdout)
    return x


def top(x):
    return max(max(x), -min(x)) or 1e-9


def trim(x, db=-34):
    """Срезает тишину в начале."""
    t = top(x) * 10 ** (db / 20)
    i = next((i for i, v in enumerate(x) if abs(v) > t), 0)
    return x[max(0, i - 16):]


def thump(f0, f1, dur):
    n, ph, x = int(dur * SR), 0.0, array.array("f")
    for i in range(n):
        t = i / n
        ph += 2 * math.pi * f0 * (f1 / f0) ** t / SR
        x.append(math.sin(ph) * min(1.0, i / (0.003 * SR)) * (1 - t) ** 2)
    return x


def layer(l):
    if l["f"] is None:
        x = thump(*l["thump"])
    else:
        f = []
        if l["speed"] != 1.0:
            f += ["aresample=%d" % SR, "asetrate=%d" % round(SR * l["speed"]), "aresample=%d" % SR]
        if l["flt"]:
            f.append(l["flt"])
        x = trim(decode(os.path.join(SRC, l["f"]), SR, 1, ",".join(f), l["ss"]))
        if l["dur"]:
            x = x[:int(l["dur"] * SR)]
            n = min(len(x), int(SR * (l["fade"] or min(0.08, l["dur"] * 0.3))))
            for i in range(n):
                x[len(x) - n + i] *= 1 - (i + 1) / n
    g = l["vol"] / top(x)
    return array.array("f", (v * g for v in x))


def mix(layers, n):
    out = array.array("f", bytes(4 * n))
    for l in layers:
        x, o = layer(l), int(l["at"] * SR / 1000)
        for i in range(min(len(x), n - o)):
            out[o + i] += x[i]
    return out


def highpass(x, hz=35):
    k = math.exp(-2 * math.pi * hz / SR)
    y, prev, acc = array.array("f", x), 0.0, 0.0
    for i, v in enumerate(x):
        acc = k * (acc + v - prev)
        prev = v
        y[i] = acc
    return y


def one_shot(name):
    length, layers = S[name]
    x = highpass(mix(layers, int(length * SR)))
    if name in DRIVE:
        g = DRIVE[name] / top(x)
        x = array.array("f", (math.tanh(v * g) for v in x))
    x = trim(x, -30)
    n = len(x)
    fin = min(n, int(0.0015 * SR))
    fout = min(n, int(SR * min(length * 0.4, 0.5 if length > 1.4 else 0.3)))
    for i in range(fin):
        x[i] *= i / fin
    for i in range(fout):
        x[n - 1 - i] *= (i / fout) ** 1.5
    return x


def level(x, amount, win=int(0.4 * SR)):
    """Выравнивает громкость петли, чтобы повтор не «дышал»."""
    rms = [math.sqrt(sum(v * v for v in x[i:i + win]) / len(x[i:i + win])) + 1e-6 for i in range(0, len(x), win)]
    mean = sum(rms) / len(rms)
    g = [min(3.0, (mean / r) ** amount) for r in rms]
    out = array.array("f", x)
    for i in range(len(x)):
        p = max(0.0, i / win - 0.5)
        k = min(int(p), len(g) - 1)
        nxt = g[min(k + 1, len(g) - 1)]
        out[i] *= g[k] + (nxt - g[k]) * (p - int(p))
    return out


def make_loop(x, length, over, search):
    """Возвращает петлю: длина подбирается по совпадению волны, хвост перехлёстывается с началом."""
    n, m = int(length * SR), int(over * SR)
    a = x[:m]
    ea = math.sqrt(sum(v * v for v in a)) or 1

    def corr(L_, step):
        b = x[L_:L_ + m]
        eb = math.sqrt(sum(b[i] ** 2 for i in range(0, len(b), step))) or 1
        return sum(a[i] * b[i] for i in range(0, len(b), step)) / (eb * ea / math.sqrt(step))

    lo, hi = max(m, n - int(search * SR)), min(len(x) - m, n + int(search * SR))
    best = max(range(lo, hi, 5), key=lambda k: corr(k, 16))
    best = max(range(best - 5, best + 6), key=lambda k: corr(k, 2))
    c = max(0.0, min(1.0, corr(best, 1)))
    out = x[:best]
    for i in range(m):
        t = (i + 0.5) / m
        # похожие куски складываем линейно, шум — по равной мощности
        fi = c * t + (1 - c) * math.sin(t * math.pi / 2)
        fo = c * (1 - t) + (1 - c) * math.cos(t * math.pi / 2)
        out[i] = x[i] * fi + x[best + i] * fo
    return out


def close_seam(x, ch, n=256):
    """Убирает ступеньку между последним и первым отсчётом петли."""
    for c in range(ch):
        d = x[c] - x[len(x) - ch + c]
        for i in range(n):
            x[len(x) - ch * (n - i) + c] += d * ((i + 1) / n) ** 2
    return x


def write_wav(path, x, sr, ch):
    pcm = array.array("h", (max(-32767, min(32767, round(v * 32767))) for v in x))
    with wave.open(path, "wb") as w:
        w.setnchannels(ch)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(pcm.tobytes())


def peak_db(path):
    r = run(["ffmpeg", "-i", path, "-af", "volumedetect", "-f", "null", "-"]).stderr.decode("utf-8", "replace")
    return float(re.search(r"max_volume: (-?[\d.]+) dB", r)[1])


def encode(x, sr, ch, name, rate, target, tmp, exact):
    """Пишет ogg и поджимает громкость, пока пик готового файла не встанет у цели.
    exact=False (музыка, атмосфера): пик только не должен превышать цель."""
    wav, ogg = os.path.join(tmp, name + ".wav"), os.path.join(OUT, name + ".ogg")
    g = 10 ** (target / 20) / top(x) if exact else 1.0
    for _ in range(8):
        write_wav(wav, [v * g for v in x], sr, ch)
        run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
             "-c:a", "libvorbis", "-b:a", rate, "-ar", str(sr), "-ac", str(ch), ogg])
        d = target - peak_db(ogg)
        if -0.3 <= d <= 0.5 or (not exact and d > 0):
            break
        g *= 10 ** ((d - 0.05) / 20)


def normalise(body, sr, ch, lufs, peak, name, tmp):
    """Общая громкость и мягкий лимитер; обрабатываем три копии подряд и берём середину — стык не портится."""
    raw, three = os.path.join(tmp, name + ".raw"), os.path.join(tmp, name + "_3.raw")
    with open(raw, "wb") as h:
        h.write(body.tobytes())
    with open(three, "wb") as h:
        h.write(body.tobytes() * 3)
    fmt = ["-f", "f32le", "-ar", str(sr), "-ac", str(ch)]
    r = run(["ffmpeg", *fmt, "-i", raw, "-af", "ebur128", "-f", "null", "-"]).stderr.decode("utf-8", "replace")
    gain = lufs - float(re.findall(r"I:\s+(-?[\d.]+) LUFS", r)[-1])
    flt = "volume=%.2fdB,alimiter=limit=%.3f:attack=3:release=60:level=disabled" % (gain, 10 ** ((peak - 0.8) / 20))
    y = array.array("f")
    y.frombytes(run(["ffmpeg", "-v", "error", *fmt, "-i", three, "-af", flt, *fmt, "-"]).stdout)
    n = len(body)
    return close_seam(y[n:2 * n], ch)


def ambience(name, tmp):
    f, start, length, over, flt, amount = AMB[name]
    x = decode(os.path.join(SRC, f), SR, 1, flt, start, length + over + 0.6)
    assert len(x) >= (length + over) * SR, name
    x = make_loop(level(x, amount) if amount else x, length, over, 0.25)
    y = normalise(x, SR, 1, AMB_LUFS, PEAK_AMB, name, tmp)
    # Vorbis на низком битрейте искажает края файла. Петлю можно начать с любого места: пробуем несколько
    # начал и оставляем то, где в готовом файле ступенька на стыке меньше всего.
    ogg, best = os.path.join(OUT, name + ".ogg"), None
    for i in range(10):
        k = i * len(y) // 10
        encode(y[k:] + y[:k], SR, 1, name, "32k", PEAK_AMB, tmp, False)
        d = decode(ogg, SR, 1)
        jump = abs(d[0] - d[-1])
        if best is None or jump < best[0]:
            with open(ogg, "rb") as h:
                best = (jump, h.read())
    with open(ogg, "wb") as h:
        h.write(best[1])


def music(name, tmp):
    f, start, length = MUSIC[name]
    x = decode(os.path.join(SRC, f), MSR, 2, "highpass=f=30")
    frames = len(x) // 2
    if length is None:
        body = x
    else:
        s, n, m = int(start * MSR), int(length * MSR), int(0.06 * MSR)
        assert s + n + m <= frames, name
        # подстройка на ±60 мс: ищем шаг, при котором волна после конца совпадает с началом
        a = [x[2 * (s + i)] for i in range(0, int(0.5 * MSR), 7)]
        k = max(range(-2646, 2647, 9), key=lambda d: sum(p * x[2 * (s + n + d + i * 7)] for i, p in enumerate(a)))
        n += k
        body = x[2 * s:2 * (s + n)]
        for i in range(m):
            t = (i + 0.5) / m
            for c in (0, 1):
                body[2 * i + c] = x[2 * (s + i) + c] * t + x[2 * (s + n + i) + c] * (1 - t)
    encode(normalise(body, MSR, 2, MUSIC_LUFS, PEAK_MUS, name, tmp), MSR, 2, name, MUSIC_RATE, PEAK_MUS, tmp, False)


def build(name, tmp):
    if name in MUSIC:
        music(name, tmp)
    elif name in AMB:
        ambience(name, tmp)
    else:
        encode(one_shot(name), SR, 1, name, "64k", PEAK_SFX, tmp, True)
    return name


def text_file(path, text):
    with open(path, "w", encoding="utf-8", newline="\n") as h:
        h.write(text)


def game_files():
    names = sorted([*S, *AMB, *MUSIC])
    for n in names:
        text_file(os.path.join(OUT, n + ".sound"), 'sound: "/art/audio/%s.ogg"\nlooping: %d\ngroup: "%s"\ngain: 1.0\n' % (
            n, n in MUSIC or n in AMB, "music" if n in MUSIC else "master"))
    text_file(os.path.join(GAME, "app", "audio.go"), "".join(
        'components {\n  id: "%s"\n  component: "/art/audio/%s.sound"\n}\n' % (n, n) for n in names
        if n not in ("music_battle", "music_dark", "music_neon")))  # эти в отдельных пакетах: tools/objects.py
    text_file(os.path.join(GAME, "src", "data", "gen", "sounds.lua"), "-- created by tools/build_audio.py\nreturn {\n%s}\n" % "".join(
        "\t%s = true,\n" % n for n in names))


def credits():
    used = {}
    for n, (_, layers) in S.items():
        for l in layers:
            if l["f"]:
                used.setdefault(l["f"].split("/")[0], []).append(n)
    for table in (AMB, MUSIC):
        for n, v in table.items():
            used.setdefault(v[0].split("/")[0], []).append(n)
    rows = []
    for d, names in used.items():
        with open(os.path.join(SRC, d, "_meta.json"), encoding="utf-8") as h:
            m = json.load(h)
        title = (TITLES.get(d) or m.get("title", d)).replace("|", "/")
        rows.append((not names[0].startswith("music_"), title.lower(), "| %s | %s | %s | %s | %s |" % (
            title, m["url"], m["author"], m["lic"], ", ".join(dict.fromkeys(names)))))
    text_file(os.path.join(OUT, "CREDITS.md"), """# Звук и музыка: источники

Все записи — CC0 1.0 (общественное достояние), указание автора не обязательно. Лицензия проверена на странице каждой записи.
С freesound взяты MP3-превью (hq), отдаваемые без входа в аккаунт; лицензия у них та же, что у записи.
Файлы обрезаны, смешаны и пережаты скриптом `tools/build_audio.py`. Низкие удары в тяжёлых звуках синтезированы им же.

| Запись | Страница | Автор | Лицензия | Где используется |
|---|---|---|---|---|
""" + "\n".join(r[2] for r in sorted(rows)) + "\n")


if __name__ == "__main__":
    if not SRC:
        raise SystemExit(__doc__)
    only = sys.argv[2:]
    os.makedirs(OUT, exist_ok=True)
    names = [n for n in [*MUSIC, *AMB, *S] if not only or n in only]
    with tempfile.TemporaryDirectory() as tmp, cf.ProcessPoolExecutor(6) as ex:
        for j in cf.as_completed([ex.submit(build, n, tmp) for n in names]):
            j.result()
    game_files()
    credits()
    size = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT) if f.endswith(".ogg"))
    print(len(names), "files built,", size, "bytes of ogg in total")
