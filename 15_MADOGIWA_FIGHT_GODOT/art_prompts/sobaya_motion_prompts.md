# そば屋 モーション画像プロンプト（窓際ファイト！）

生成した19枚は `textures/poses/sobaya_*.png` に組み込み済み。

格闘ゲームの絵の差し替え用に、そば屋のポーズ画像を1枚ずつ生成するためのプロンプト集。
プロンプトは英語（生成モデル向け）、説明は日本語。

## 生成のルール（全カット共通・必須）

- **参照画像として `02_CHARACTERS/Sobaya_sheet.png` を必ず添付する**（CLAUDE.md の画像生成ルール）。同定句や記憶だけで生成しない。
- 1回の生成で1ポーズ。下の「共通ブロック」の後ろに、各カットの「ポーズ」を足して使う。
- 全カットで**同じキャンバス・同じ縮尺・同じ足元の高さ**にそろえる（ゲーム内で切り替えたときにガタつかないため）。
- エフェクト（光・窓・衝撃波・効果線・文字）は**描かない**。ゲーム側で描く。
- 受け取った画像は、`02_CHARACTERS/01_Sobaya.md` のシート照合チェックリスト8項目でPASS/FAILを判定してから組み込む。

## 共通ブロック（各プロンプトの先頭に付ける）

```
Use the attached character sheet as the identity reference for "Sobaya". Generate ONE full-body pose of Sobaya for a 2D fighting game sprite.

Canvas and framing (identical for every frame):
- Portrait canvas 1024x1536, plain flat light-gray background (#D9D9D9), no floor texture, no shadow on the background.
- Full body visible, nothing cropped. Feet resting on an invisible floor line at 92% of the canvas height. The top of his hair at about 12% of the canvas height when standing upright (keep the same scale in every frame; do not zoom).
- Three-quarter view with his body turned toward screen-right (he is facing an opponent on the right). The mask must stay visible.
- Same photorealistic studio-render style, lighting and color as the reference sheet.

PRESERVE (count and check every item):
- Face completely covered by a hard white mask. Exactly 2 large round black eye holes, pitch black inside (no eyeballs, eyelids, lashes or brows). No realistic nose or lips; the mouth is exactly 1 short horizontal black slit.
- Exactly 4 vertical red markings, left-right symmetric: 1 on the inner side and 1 on the outer side of each eye hole. Exactly 1 small black dot in the center of the forehead.
- Short spiky black hair sticking out above the mask (also visible from behind).
- All exposed skin (neck, arms, hands) is neutral gray, never flesh-toned.
- Hulking 180 cm / 100 kg build with thick arms and a heavy torso (not a lean bodybuilder, no six-pack).
- Plain white short-sleeve T-shirt, black/charcoal jeans, white sneakers. No suit, no gloves, no jacket.
- When the beer mug appears: a large clear glass mug with a handle, filled with amber beer and a white foam head (never a can, bottle or tumbler). He holds it by the handle in his RIGHT hand unless the pose says otherwise.

Do NOT carry over from the sheet: the sheet's poses, panel layout, panel borders, text labels (SOBAYA, AGE, FRONT/SIDE/BACK, captions), color palette swatches, close-up insets, or the beige background.
No visual effects, no motion lines, no speech bubbles, no text, no extra characters.
```

## カット一覧（ゲームで使う順）

ファイル名は `sobaya_<動き>_<番号>.png`。最低限なら ★ の3枚（弱・強・必殺の決めポーズ）＋立ち1枚から試せる。

### 立ち・移動

**sobaya_idle_1.png** ★
```
Pose: neutral fighting stance. Feet shoulder-width apart, knees slightly bent, weight centered. Left fist raised loosely in front of his chest. Right hand holds the beer mug at chest height, foam level and not spilling. Calm, confident posture.
```

**sobaya_idle_2.png**
```
Pose: same stance as the neutral fighting stance, but breathing in: shoulders raised by a few centimeters and chest slightly expanded. Everything else identical (same feet position, same mug height).
```

**sobaya_walk_1.png 〜 sobaya_walk_4.png**（4枚で一歩のループ）
```
Pose (walk cycle frame 1 of 4): stepping forward toward screen-right, left foot forward touching the floor with the heel, right foot behind on its toes. Left fist up in guard, beer mug held steady at chest height in the right hand.
```
```
Pose (walk cycle frame 2 of 4): passing position, both feet under the body, left leg straight bearing weight, right knee bent lifting the foot. Guard and mug unchanged.
```
```
Pose (walk cycle frame 3 of 4): right foot forward touching the floor with the heel, left foot behind on its toes. Guard and mug unchanged.
```
```
Pose (walk cycle frame 4 of 4): passing position, right leg straight bearing weight, left knee bent lifting the foot. Guard and mug unchanged.
```

**sobaya_jump_1.png**
```
Pose: airborne jump. Both knees tucked up toward the chest, feet off the floor line (the soles about 15% of the canvas height above it). Left arm tucked, beer mug held upright close to his chest with the right hand so nothing spills.
```

**sobaya_guard_1.png**
```
Pose: blocking. Left forearm raised vertically in front of his mask and chest, body leaning slightly back, knees bent. The beer mug in his right hand is pulled back behind his hip to protect it.
```

### 弱攻撃（普通のパンチ）

**sobaya_light_1.png**（構え）
```
Pose: punch wind-up. Left fist pulled back next to his left cheek, shoulders rotated away from the opponent, weight on the back foot. Beer mug held at chest height in the right hand.
```

**sobaya_light_2.png** ★（当てる瞬間）
```
Pose: straight left punch at full extension toward screen-right, at the opponent's chest height. Left arm fully extended with a clenched gray fist, shoulder driven forward, weight shifted onto the front foot. Beer mug still held upright at chest height in the right hand.
```

### 強攻撃（ビールジョッキで叩く）

**sobaya_heavy_1.png**（振りかぶり）
```
Pose: overhead wind-up. Right arm raised high above and behind his head, holding the beer mug firmly by the handle, the mug upright. Left arm extended forward for balance, back arched slightly, weight on the back foot.
```

**sobaya_heavy_2.png** ★（当てる瞬間）
```
Pose: downward swing at the moment of impact. Right arm swung down and forward toward screen-right, the beer mug at the opponent's shoulder height, still gripped by the handle and NOT let go (the mug is not thrown). A little foam lifts off the top of the beer, but the glass is intact. Body leaning forward, front knee bent.
```

**sobaya_heavy_3.png**（戻り）
```
Pose: follow-through after the swing. Right arm low in front of his hips, mug still in hand and upright again, body bent slightly forward, starting to return to his stance.
```

### 必殺技「窓際送り」（「一流は窓際を作り出す」）

窓・光・吸い込みはゲーム側で描くので、絵はそば屋のポーズだけ。

**sobaya_special_1.png**（ため）
```
Pose: dramatic summoning stance. Feet planted wide, knees bent. Left hand raised in front of his mask with the palm open and fingers spread, as if framing something in the distance toward screen-right. Beer mug held calmly at his chest in the right hand. Confident, theatrical.
```

**sobaya_special_2.png** ★（窓を作り出す瞬間）
```
Pose: commanding gesture. Left arm thrust fully forward and slightly upward toward screen-right with the palm open and facing outward, as if opening a window in the air. Chest pushed forward, chin raised proudly. Beer mug raised slightly in the right hand like a toast.
```

**sobaya_special_3.png**（決め）
```
Pose: satisfied finishing pose after the move. Standing tall, left hand lowered and relaxed, beer mug raised to chest height in the right hand as if about to take a calm sip. Relaxed shoulders, composed.
```

### やられ・KO・勝利

**sobaya_hit_1.png**
```
Pose: recoiling from a hit. Upper body knocked back away from screen-right, head tilted back, left arm flung out to the side, knees buckling slightly. The beer mug is still held safely in the right hand, tilted but not spilling.
```

**sobaya_ko_1.png**
```
Pose: comical defeat. Sitting on the floor with legs stretched forward, upper body leaning back on his left hand, head tilted as if dizzy. The beer mug is still held upright in the right hand, safe and unspilled. Light-hearted, not painful.
```

**sobaya_win_1.png**
```
Pose: victory toast. Standing tall facing slightly toward the camera, right arm raising the beer mug high above his head in celebration, foam head intact. Left fist on his hip. Proud, cheerful body language.
```

## 受け取ったあとにゲームへ入れる手順（こちらで行う）

1. シート照合チェックリスト8項目を1枚ずつ判定（FAILは再生成を依頼）
2. 背景を抜いて透過PNGにし、足元の高さ・縮尺がそろっているか確認
3. 動き・技のタイミングに合わせてコマを切り替える（絵が無い動きは今の動かし方のまま）
4. 比較の動画を書き出して確認
