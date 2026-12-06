# Bộ tranh 2027: prompt hoàn chỉnh của 12 bức

Bản để dán thẳng vào công cụ gen ảnh. Ý tưởng, logic, lịch sử thử và bài học nằm ở [2027.md](2027.md); luật chung ở `docs/daily-challenge.md` mục 3. Khi một bức được sửa sau lần gen, sửa cả prompt ở đây để lần gen sau không lặp lỗi cũ.

## Cách dùng

- **Ảnh mẫu phong cách:** bức 10 (ốc, lần 3 đã sửa mắt) cho cả 12 bức, mức ảnh hưởng cao (Midjourney: `--sref <link bức 10> --sw 200 --ar 1:1`). Không dùng `--style raw`.
- **Ảnh tham chiếu bố cục** (nếu bức đó đã có lần thử đạt bố cục): mức ảnh hưởng thấp, ghi ở đầu từng bức.
- Gen 4–8 ảnh mỗi lần, tải file gốc, phóng lên 2048 px bằng upscaler giữ nét, rồi soát theo tiêu chí ở `2027.md` mục 5.
- Công cụ có ô negative riêng thì dán **Negative chung** vào đó; khối `EXCLUDE` vẫn giữ trong prompt.

## Khuôn cắt (để đặt phần đắt nhất của chủ thể trọn trong một ô)

Toạ độ tính theo phần trăm, gốc ở góc trên trái. Các hàng cao bằng nhau; số trong ngoặc là chỗ cắt dọc của từng hàng.

| Mảnh | Hàng | Cắt dọc của từng hàng |
|---|---|---|
| 5 | 2 hàng (0–50, 50–100) | hàng 1: 46 · hàng 2: 36, 66 |
| 8 | 3 hàng (0–33, 33–67, 67–100) | hàng 1: 30, 66 · hàng 2: 46 · hàng 3: 34, 64 |
| 10 | 3 hàng (0–33, 33–67, 67–100) | hàng 1: 30, 66 · hàng 2: 27, 51, 74 · hàng 3: 36, 66 |
| 15 | 4 hàng (0–25, 25–50, 50–75, 75–100) | hàng 1: 27, 49, 72 · hàng 2: 36, 66 · hàng 3: 25, 52, 74 · hàng 4: 22, 50, 76 |

Mép mảnh có khớp lồi lõm nên chừa vài phần trăm quanh đường cắt.

## Phần chung

**STYLE** (giống hệt ở cả 12 bức, luôn đứng đầu):

```text
STYLE: a hand-painted mid-century picture-book illustration in gouache, in exactly
the style and surface of the reference image: bold, stylized, decorative shapes
designed by the illustrator, a limited palette of flat, opaque colours with cream
accents, visible dry-brush strokes inside every flat area, uneven hand-painted edges,
paper grain. Light is shown only with flat shapes of lighter opaque paint, never with
glow, bloom or soft gradients. Flattened, graphic perspective; depth only from
layered planes, further things paler and cooler. No camera effects, no realistic
lighting, no photographic detail. It must look invented and composed by an artist,
not traced from a photograph. Square, full-bleed, edge to edge, no border.
```

**Negative chung:**

```text
photorealistic, photograph, camera perspective, depth of field, realistic lighting,
digital painting, concept art, airbrushed, smooth gradients, texture overlay,
hyperdetailed rendering, 3D render, glossy, impasto, palette knife, outlines,
glow, bloom, light halo, luminous gradients, translucent, cartoon faces, smiling
animals, crowded background, text, letters, watermark, signature, border, frame,
rounded corners, people, human, church, bell tower, steeple, dome, mosque, temple,
pagoda, cross
```

---

## Bức 1: Cá chép vượt mây / The Koi above the Falls (5 mảnh)

Tham chiếu bố cục: bản cá chép cách điệu (thử màu bột lần 2). Ô cuối: ô trên phải (x 46–100, y 0–50), chứa đầu và mắt cá.

```text
STYLE: a hand-painted mid-century picture-book illustration in gouache, in exactly
the style and surface of the reference image: bold, stylized, decorative shapes
designed by the illustrator, a limited palette of flat, opaque colours with cream
accents, visible dry-brush strokes inside every flat area, uneven hand-painted edges,
paper grain. Light is shown only with flat shapes of lighter opaque paint, never with
glow, bloom or soft gradients. Flattened, graphic perspective; depth only from
layered planes, further things paler and cooler. No camera effects, no realistic
lighting, no photographic detail. It must look invented and composed by an artist,
not traced from a photograph. Square, full-bleed, edge to edge, no border.

SCENE: high in the sky among dawn clouds, a steep stream of water pours down from
the upper right to the lower left. A giant koi swims up the stream toward the upper
right, as the old East Asian tale tells of the carp that climbs the waterfall. The
koi is half in the water: a crest of foam breaks at its head and a V-shaped wake
spreads behind it. The stream runs out past the edges of the frame.

SUBJECT: the koi is large, on a diagonal, and fills most of the frame. Its head and
eye are in the upper-right quarter: right of the middle and above the horizontal
centre line, well inside the edges. A simple round fish eye: a dark round pupil
inside a round cream ring, no eyelid, no eye-white shape. Red and cream patches as
flat shapes, scales as a simple repeating pattern of painted arcs, two short barbels
at the corners of the mouth. The fins are flat opaque shapes with a few dry-brush
strokes, no outlines. The koi is painted exactly like the water and the clouds.

AROUND IT: stylized dawn clouds as rounded, layered flat shapes, paler toward the
back; foam as rhythmic curling crests of cream paint; the sky in flat bands of peach
and soft gold. Nothing else.

COLOUR: vermilion, cream, jade, deep teal, peach, soft gold.

COMPOSITION: simple and bold, one large subject that fills most of the frame,
readable at a very small size. Only the koi, the water, the clouds and the sky;
nothing else.

EXCLUDE: text, letters, numbers, signs, logos, signature, border, frame, human
figures, religious buildings, cartoon smiles, photorealism, dragons, dragon whiskers,
long whiskers, closed or sleepy eyes, eyelids, human eyes, almond-shaped eyes, a
waterfall seen whole, cliffs, gates, birds, glow, bloom, light rays.
```

**Soát:** mắt tròn kiểu mắt cá, không mí; đầu và mắt trọn trong ô trên phải; râu ngắn ở khoé miệng.

---

## Bức 2: Hòn đảo biết bơi / The Swimming Island (5 mảnh)

Điều thật → điều lạ: rùa biển bơi rất xa giữa đại dương, và truyền thuyết nhiều nơi kể về rùa khổng lồ cõng đảo; ở đây hòn đảo có cả hải đăng, rùa vẫn bơi. Ô cuối: ô dưới trái (x 0–36, y 50–100), chứa đầu và mắt rùa.

```text
STYLE: a hand-painted mid-century picture-book illustration in gouache, in exactly
the style and surface of the reference image: bold, stylized, decorative shapes
designed by the illustrator, a limited palette of flat, opaque colours with cream
accents, visible dry-brush strokes inside every flat area, uneven hand-painted edges,
paper grain. Light is shown only with flat shapes of lighter opaque paint, never with
glow, bloom or soft gradients. Flattened, graphic perspective; depth only from
layered planes, further things paler and cooler. No camera effects, no realistic
lighting, no photographic detail. It must look invented and composed by an artist,
not traced from a photograph. Square, full-bleed, edge to edge, no border.

SCENE: midday on a calm, clear tropical sea. A giant green sea turtle swims slowly
toward the lower left, carrying a small island on its shell: a mound of white sand,
two leaning coconut palms and one small white lighthouse.

SUBJECT: the turtle and its island fill most of the frame, seen from slightly above
and from the side. The turtle's head and front flipper are in the lower-left part of
the image: left of one third of the width and below the horizontal centre line, well
inside the edges. One simple round turtle eye: a dark round pupil in a dark ring,
no eyelid shape, no eyebrow; a calm closed beak, no smile. Its head is olive green
with a pattern of flat cream-edged scales painted as a simple mosaic. Its shell is
almost hidden under the island: only a rim of brown and ochre shell plates shows
around the sand. The island sits on the shell like a cap: smooth white sand, two
coconut palms leaning the same way, and the lighthouse near the back of the island,
a short round white tower with one red band and a small dark lantern room on top,
its light off at midday. Front flippers just under the clear surface, painted as
paler, bluer flat shapes; the back of the turtle trails a V-shaped wake of cream
paint. Its short shadow falls straight down into the water.

AROUND IT: the sea in flat bands of turquoise and deeper blue, a few rhythmic ripple
shapes in cream, and a pale sky with two or three thin flat clouds near the top.
Nothing else.

COLOUR: turquoise, deep sea blue, white sand, cream, olive green, ochre, brown,
lighthouse red.

COMPOSITION: simple and bold, one large subject that fills most of the frame,
readable at a very small size. Only the turtle, its island with the two palms and the
lighthouse, the sea and the sky; nothing else.

EXCLUDE: text, letters, numbers, signs, logos, signature, border, frame, human
figures, religious buildings, cartoon smiles, photorealism, boats, ships, birds,
fish, coral reef, other islands, a beach shoreline, houses on the island, a light
beam from the lighthouse, light rays, glow, bloom, human eyes, eyelids, eyebrows,
a tortoise, legs with feet, a turtle out of the water.
```

**Soát:** rùa biển (chân chèo), không phải rùa cạn; đèn hải đăng tắt, không chùm sáng; mắt trọn trong ô dưới trái.

---

## Bức 3: Thuyền lá sen / The Lotus Leaf Boat (5 mảnh)

Điều thật → điều lạ: ếch ngồi trên lá sen; ở đây lá sen thành con thuyền, ếch chống sào như người lái đò trên đầm. Vùng: một đầm sen ở đồng bằng Bắc Bộ Việt Nam đầu hè. Ô cuối: ô trên phải (x 46–100, y 0–50), chứa đầu và mắt ếch.

```text
STYLE: a hand-painted mid-century picture-book illustration in gouache, in exactly
the style and surface of the reference image: bold, stylized, decorative shapes
designed by the illustrator, a limited palette of flat, opaque colours with cream
accents, visible dry-brush strokes inside every flat area, uneven hand-painted edges,
paper grain. Light is shown only with flat shapes of lighter opaque paint, never with
glow, bloom or soft gradients. Flattened, graphic perspective; depth only from
layered planes, further things paler and cooler. No camera effects, no realistic
lighting, no photographic detail. It must look invented and composed by an artist,
not traced from a photograph. Square, full-bleed, edge to edge, no border.

SCENE: a summer afternoon on a lotus pond in the Red River Delta of northern Vietnam.
One huge round lotus leaf, its edge curled up like the rim of a bowl, floats across
the pond as a little boat. A rice-field frog stands at its back end and pushes the
leaf along with one long, straight lotus stalk used as a punting pole, the way a
ferryman pushes a small boat across a pond. Everything in the picture belongs to
this one place and season.

SUBJECT: seen from slightly above, the leaf-boat fills most of the frame on a gentle
diagonal, moving toward the lower left. The leaf is one big flat green shape with
pale veins painted as a simple radiating pattern, its curled rim lighter where the
afternoon sun from the right falls on it, a few round drops of water as cream dots.
The frog stands on the right end of the leaf, its head and eye in the upper-right
quarter of the image: right of the middle and above the horizontal centre line, well
inside the edges. A plain olive-brown rice-field frog with a pale belly and a few
darker blotches as flat dabs, two simple round golden eyes with a dark horizontal
pupil, no eyelids, no eyebrows, a closed mouth, no smile, no clothes. Both front
feet hold the pole; the pole's lower end goes down into the water beside the leaf.
In the middle of the leaf lie two pink lotus flowers and three seed pods, as if the
frog is carrying them home.

AROUND IT: the calm pond seen from above, so there is no sky: dark green-brown water
in flat bands with soft cream ripple lines, and around the edges of the frame a few
other lotus leaves standing above the water on their stalks, with two or three pink
lotus flowers and buds, paler and cooler further back. Nothing else.

COLOUR: lotus green, deep pond green, sunlit yellow-green, lotus pink, cream, olive
brown, soft gold.

COMPOSITION: simple and bold, one large subject that fills most of the frame,
readable at a very small size. Only the leaf-boat, the frog with its pole, the lotus
flowers and pods it carries, the pond and a few lotus leaves and flowers at the
edges; nothing else.

EXCLUDE: text, letters, numbers, signs, logos, signature, border, frame, human
figures, religious buildings, pagodas, conical hats, cartoon smiles, photorealism,
water lilies, lily pads with a notch, a tree frog, a toad, a frog with clothes or a
crown, an oar, a sail, a rudder, ropes, dragonflies, fish, ducks, houses, sky, glow,
bloom, light rays, human eyes.
```

**Soát:** lá sen tròn không có khía (khía là lá súng); ếch đồng, không phải ếch cây xanh lá mắt đỏ; sào xuống tận nước; mắt ếch trọn trong ô trên phải.

---

## Bức 4: Ngôi nhà theo đàn sếu / Carried by Cranes (8 mảnh)

Lần 4. Tham chiếu bố cục: lần 3, mức ảnh hưởng thấp. Ô cuối: ô giữa của hàng trên (x 30–66, y 0–33), chứa năm con sếu mang nhà. Nhà nằm ở hàng giữa, bị đường cắt 46% chia đôi: chấp nhận.

```text
STYLE: a hand-painted mid-century picture-book illustration in gouache, in exactly
the style and surface of the reference image: bold, stylized, decorative shapes
designed by the illustrator, a limited palette of flat, opaque colours with cream
accents, visible dry-brush strokes inside every flat area, uneven hand-painted edges,
paper grain. Light is shown only with flat shapes of lighter opaque paint, never with
glow, bloom or soft gradients. Flattened, graphic perspective; depth only from
layered planes, further things paler and cooler. No camera effects, no realistic
lighting, no photographic detail. It must look invented and composed by an artist,
not traced from a photograph. Square, full-bleed, edge to edge, no border.

SCENE: the last morning of winter over the snowy rice fields of an old farming village
on the Kanto plain in Japan, long ago, when red-crowned cranes still spent the winter
there. Today the whole flock of cranes is leaving for the north. The last five cranes
of the flock take with them the little farmhouse they have wintered beside all season.
Everything in the picture belongs to this one place and season.

SUBJECT: high in the upper left, the flock flies away toward the distant northern
mountains: a long V of many small red-crowned cranes, smaller and paler the further
they go. Following them, five larger red-crowned cranes (white bodies, black necks
and wing tips, a small red cap) fly in a small, tight group directly above the house,
in the top third of the image, between one third and two thirds of its width, wings
spread, all heading toward the upper left. Each crane has one simple round dark eye,
no eyelid. Each of the five bites the end of one thin straw cord, no thicker than its
legs: the beak slightly open, the cord clamped between the two halves of the beak.
Because the five cranes fly directly above the house, each cord hangs almost straight
down from the beak, in front of the crane's chest, never touching or crossing a wing
or the body. The five cords meet in one small knot above the roof; from that knot,
four thin cords run straight down to the four corners of the house, tied to the
corner posts under the eaves. Nothing else is tied around the house; its walls,
doors and roof stay fully visible. The house hangs in the middle of the image: a
small traditional Japanese farmhouse (minka) with a thick hipped thatched roof under
snow, dark timber walls, paper sliding doors, and a small, nearly used-up stack of
firewood under the eaves. It was lifted from the ground, so a clump of frozen earth
with dry grass and a few small roots still clings under its floor. The house is the
clear centre of the picture. The cranes and the house are painted exactly like the
fields: flat opaque shapes, dry-brush strokes, no outlines.

AROUND IT: calm and simple, still winter. Below, rice fields still mostly covered in
snow, with old straw stubble showing only along the field ridges and beside a narrow
stream, and low rounded wooded hills in the distance, paler and bluer as they go back.
On the ground below the house, a small rectangle of bare dark earth where the house
used to stand. On the lower right, two Japanese red pines with tall, reddish, gently
leaning trunks and loose, natural crowns with snow. A low morning sun on the right as
a flat pale-yellow disc with a clean edge, so the right side of the house and the
cranes' wings carry flat warm light. A few thin flat clouds. No other animals.

COLOUR: snow white, cream, pale winter blue, slate blue, pine green, reddish-brown,
red, straw gold, dark earth brown.

COMPOSITION: one large central subject with one or two secondary elements; calm
surroundings. The house and its five cranes form one group, following the departing
flock toward the upper left; the fields stay quiet.

EXCLUDE: text, letters, numbers, signs, logos, signature, border, frame, human
figures, religious buildings, shrines, temples, torii gates, pagodas, Mount Fuji,
cherry blossoms, plum blossoms, flowers, green grass, persimmons, balloons, cranes
standing on the ground, steep A-frame gasshō roofs, bonsai-shaped pines, sharp alpine
peaks, chimney smoke, ropes tied to the beaks, ropes touching the wings, harnesses,
dangling ropes, extra ropes, a crane with two ropes, thick ropes, ropes wrapped
around the house, parcel binding, ropes across the walls or doors, cartoon smiles,
photorealism, human eyes, glow, halo around the sun, bloom, light rays.
```

**Soát:** theo `2027.md` mục 4, bức 4.

---

## Bức 5: Ốc đảo đi bộ / The Walking Oasis (8 mảnh)

Điều thật → điều lạ: lạc đà chở nước qua sa mạc; con này mang theo cả ốc đảo. Vùng: sa mạc Sahara phía bắc châu Phi (lạc đà một bướu, chà là, gà gô cát). Vật phụ có lý do: gà gô cát thật sự bay rất xa lúc chiều tối để tìm nước, nên chúng bay theo cái hồ; dấu chân sau lưng cho thấy lạc đà đang đi. Ô cuối: ô trái của hàng giữa (x 0–46, y 33–67), chứa đầu và mắt lạc đà.

```text
STYLE: a hand-painted mid-century picture-book illustration in gouache, in exactly
the style and surface of the reference image: bold, stylized, decorative shapes
designed by the illustrator, a limited palette of flat, opaque colours with cream
accents, visible dry-brush strokes inside every flat area, uneven hand-painted edges,
paper grain. Light is shown only with flat shapes of lighter opaque paint, never with
glow, bloom or soft gradients. Flattened, graphic perspective; depth only from
layered planes, further things paler and cooler. No camera effects, no realistic
lighting, no photographic detail. It must look invented and composed by an artist,
not traced from a photograph. Square, full-bleed, edge to edge, no border.

SCENE: sunset over the great sand dunes of the Sahara in North Africa. Camels have
always carried water across the desert; this one carries a whole oasis. A single
dromedary walks slowly toward the left along the crest of a dune, with a little
oasis on its back. Everything in the picture belongs to this one place.

SUBJECT: the camel is large and seen from the side, filling the middle of the frame.
Its head and eye are in the left half of the image, in the middle third of its
height, well inside the left edge. One simple dark eye with a few short lashes, no
eyelid shape, a calm closed mouth, no smile. A sandy-ochre body painted as flat
shapes with dry-brush strokes, one hump, long legs in mid-step. On its back, resting
over the hump on a thick mound of earth, is the oasis: a small round pool of still
water edged with smooth stones, three date palms leaning gently with hanging clusters
of orange dates, a few low green shrubs and tufts of grass. The pool reflects the
evening sky as flat bands of orange and violet. A few small roots and a crumbling
edge of earth hang from the mound over the camel's flanks; nothing ties it on.

AROUND IT: calm and simple. Behind the camel, its line of footprints curves back over
the dune. Wave after wave of smooth dunes in flat bands, warm orange in front, then
rose, then violet and paler toward the horizon. A low sun on the left as a flat
pale-gold disc with a clean edge, half behind the far dunes, so the camel's front
and the palms' left sides carry flat warm light and long violet shadows fall to the
right. A small flock of sandgrouse, brown and cream, flies in from the right toward
the pool. A few thin flat clouds. Nothing else.

COLOUR: burnt orange, apricot, rose, violet, deep plum, sand ochre, palm green, date
orange, cream.

COMPOSITION: one large central subject with one or two secondary elements; calm
surroundings. The camel and its oasis are the centre; the flying sandgrouse and the
footprints are the only secondary elements.

EXCLUDE: text, letters, numbers, signs, logos, signature, border, frame, human
figures, riders, tents, a caravan, other camels, saddles, harnesses, ropes, baskets,
water jars, pyramids, mosques, minarets, domes, ruins, cacti, Bactrian camel with two
humps, coconut palms, sand storms, cartoon smiles, photorealism, human eyes, glow,
halo around the sun, bloom, light rays.
```

**Soát:** một bướu; không xương rồng (cây châu Mỹ); không dây buộc ốc đảo; đầu lạc đà trọn trong ô trái của hàng giữa, không chạm đường 46%.

---

## Bức 6: Khinh khí cầu ấm trà / The Teapot Balloon (8 mảnh)

Điều thật → điều lạ: hơi nóng bốc lên, ấm trà sôi thì bốc hơi; ở đây hơi của chính ấm trà gom thành một đám mây tròn và nâng ấm bay như khinh khí cầu. Vùng: đồi chè Phúc Kiến, Trung Hoa (vùng chè ô long An Khê, cạnh vùng nhà đất tròn thổ lâu), với ấm đất nung tử sa. Vật phụ có lý do: thổ lâu là nhà của chính vùng đồi chè đó. Ô cuối: ô phải của hàng giữa (x 46–100, y 33–67), chứa cái ấm.

```text
STYLE: a hand-painted mid-century picture-book illustration in gouache, in exactly
the style and surface of the reference image: bold, stylized, decorative shapes
designed by the illustrator, a limited palette of flat, opaque colours with cream
accents, visible dry-brush strokes inside every flat area, uneven hand-painted edges,
paper grain. Light is shown only with flat shapes of lighter opaque paint, never with
glow, bloom or soft gradients. Flattened, graphic perspective; depth only from
layered planes, further things paler and cooler. No camera effects, no realistic
lighting, no photographic detail. It must look invented and composed by an artist,
not traced from a photograph. Square, full-bleed, edge to edge, no border.

SCENE: a misty early morning over the terraced tea hills of Fujian in southern China.
A small clay teapot of freshly brewed tea floats up into the air, lifted by its own
steam: the steam rising from its lid and spout gathers just above it into one big
round cloud, and the teapot hangs beneath that cloud the way a basket hangs under a
hot-air balloon. Everything in the picture belongs to this one place.

SUBJECT: the teapot and its cloud are large, slightly right of the centre. The teapot
itself is in the right half of the image, in the middle third of its height, well
inside the edges and clear of the vertical centre line. A plain round unglazed
purple-brown clay teapot (zisha): round body, short curved spout, a loop handle, a
small flat lid with a round knob; no decoration, no carving, no writing. Painted as
flat opaque shapes with a lighter flat patch on its left where the morning light
falls. Two thin ribbons of steam rise from the lid and the spout and swell into the
cloud above: one big, round, cream-white cloud made of layered rounded shapes, the
lightest shape in the picture, touching the teapot only through the two ribbons of
steam. Nothing ties the teapot to the cloud. A few small tea leaves drift beside it.

AROUND IT: calm and simple. Below, rounded hills covered in neat curving rows of tea
bushes, row after row, as a rhythmic pattern of green stripes; bands of white
morning mist lying between the hills, further hills paler and bluer. In the valley
on the lower left, one round earthen tulou house with its dark tiled ring roof, half
in the mist. A pale morning sun on the left as a flat cream disc with a clean edge.
Nothing else.

COLOUR: tea green, deep green, sage, mist white, cream, pale blue-grey, purple-brown
clay, soft ochre.

COMPOSITION: one large central subject with one or two secondary elements; calm
surroundings. The teapot and its steam cloud are the centre; the tulou in the valley
is the only secondary element.

EXCLUDE: text, letters, numbers, Chinese characters, seals, inscriptions, signs,
logos, signature, border, frame, human figures, tea pickers, religious buildings,
pagodas, temples, dragons, pandas, red lanterns, cups, a tray, blue-and-white
porcelain, a metal kettle, a glazed teapot, a real hot-air balloon, a balloon
envelope, a basket, ropes, a fire or flame, chimney smoke, cartoon smiles,
photorealism, glow, bloom, light rays.
```

**Soát:** ấm đất nung trơn, không chữ khắc; không có túi khinh khí cầu thật hay dây; ấm trọn trong ô phải của hàng giữa.

---

## Bức 7: Cá voi trên bến cảng / Whale over the Harbour (10 mảnh)

Prompt lần 2 đã đạt, gộp thêm mọi lần sửa (mắt, thuyền, mèo, đuôi mèo) để lần gen lại không lặp lỗi. Ảnh mẫu phong cách: bức 10; tham chiếu bố cục: lần 2. Ô cuối: ô phải của hàng trên (x 66–100, y 0–33), chứa đầu và mắt cá voi. Ba con mèo trọn trong ô trái của hàng dưới (x 0–36, y 67–100).

```text
STYLE: a hand-painted mid-century picture-book illustration in gouache, in exactly
the style and surface of the reference image: bold, stylized, decorative shapes
designed by the illustrator, a limited palette of flat, opaque colours with cream
accents, visible dry-brush strokes inside every flat area, uneven hand-painted edges,
paper grain. Light is shown only with flat shapes of lighter opaque paint, never with
glow, bloom or soft gradients. Flattened, graphic perspective; depth only from
layered planes, further things paler and cooler. No camera effects, no realistic
lighting, no photographic detail. It must look invented and composed by an artist,
not traced from a photograph. Square, full-bleed, edge to edge, no border.

SCENE: a giant gentle whale swims slowly through the night sky above a small
sleeping harbour town on a European coast. Everything in the picture belongs to this
one place.

SUBJECT: the whale is large and crosses the upper half of the frame on a gentle
diagonal: its tail in the upper-left corner, its head in the upper-right, with one
simple round whale eye (a dark round pupil, no eyelid, no white ring, no highlight
dot) in the top third of the image, well inside the right edge. One long pectoral fin
reaches down toward the rooftops. Its body is one big flat, opaque shape: a
teal-blue back with a pattern of flat pale-cyan spots, a cream belly with a few
painted grooves, a few tiny cream dots on the chin. The whale is the lightest shape
in the night sky. Around it, a flat, slightly paler ring of sky painted with dry
brush. On the roofs beneath it, flat pale-cyan patches where its light falls.

AROUND IT: calm and simple. A row of simple stone houses with lit windows along the
harbour, seen from slightly above at a three-quarter angle. Three cats sit on a roof
ridge in the lower-left, low in the bottom third of the image and inside its left
third, seen from behind, looking up at the whale: a calico with orange patches, a
black cat and a ginger tabby, each with its own tail in its own colour hanging down
the roof. The cats are painted exactly like the roof tiles: flat opaque shapes with
rough dry-brush strokes, patches and stripes as uneven dabs, no outlines, no rim
light, no fine whisker lines. Three small empty wooden rowing boats are moored side
by side against the stone quay wall below the houses, bows pointing the same way,
each tied by a short rope to an iron ring in the quay, seen at the same angle as the
houses: a darker inside with a seat and two oars, cream hulls with a terracotta
stripe. The yellow reflections on the water fall straight down below the lit
windows; the open water in the middle holds only the whale's reflection as flat
rhythmic bands of pale cyan. Stars as small cream dots. Nothing else.

COLOUR: deep indigo, Prussian blue, teal, pale cyan, lamp yellow, terracotta, cream.

COMPOSITION: one central subject in its setting; the setting is calm and simple so
the whale stands out.

EXCLUDE: text, letters, numbers, signs, boat names, logos, signature, border, frame,
human figures, religious buildings, towers, cartoon smiles, photorealism, eyelids,
human eyes, glow, bloom, soft light halo, light rays, luminous gradients, translucent
body, neon, barnacle rings, masts, sails, rigging, lanterns on the boats, boats
floating in open water, whiskers.
```

**Soát:** theo `2027.md` mục 4, bức 7.

---

## Bức 8: Chuyến tàu đom đóm / The Firefly Express (10 mảnh)

Điều thật → điều lạ: đầu mùa mưa, đom đóm bay sáng trên ruộng lúa; ở đây chúng thắp sáng các toa của chuyến tàu đêm, mỗi toa là một lọ thuỷ tinh lớn đầy đom đóm. Vùng: miền Trung Java, Indonesia (ruộng bậc thang, đường sắt khổ hẹp với đầu máy hơi nước cũ, dừa, tre, nhà mái ngói limasan). Ánh sáng có nguồn: đèn đầu máy và các lọ đom đóm, mảng vàng chanh trên ruộng là đom đóm bay. Ô cuối: ô phải của hàng giữa (x 74–100, y 33–67), chứa đầu máy.

```text
STYLE: a hand-painted mid-century picture-book illustration in gouache, in exactly
the style and surface of the reference image: bold, stylized, decorative shapes
designed by the illustrator, a limited palette of flat, opaque colours with cream
accents, visible dry-brush strokes inside every flat area, uneven hand-painted edges,
paper grain. Light is shown only with flat shapes of lighter opaque paint, never with
glow, bloom or soft gradients. Flattened, graphic perspective; depth only from
layered planes, further things paler and cooler. No camera effects, no realistic
lighting, no photographic detail. It must look invented and composed by an artist,
not traced from a photograph. Square, full-bleed, edge to edge, no border.

SCENE: dusk at the start of the rainy season among the rice terraces of Central Java,
Indonesia, when fireflies come out over the wet fields. A little old narrow-gauge
steam train runs along a curving track cut into the terraces, and its carriages are
large glass jars full of fireflies. Everything in the picture belongs to this one
place and season.

SUBJECT: the train curves across the middle third of the image from the left to the
right, seen from the side and slightly above. The small dark-green steam locomotive
leads on the right, fully inside the right quarter of the image and the middle third
of its height, well inside the edges: a tall chimney with a small puff of grey
steam, red wheels, a round front lamp painted as a flat pale-yellow disc, its cab
window dark. Behind it, four carriages, each one large round glass jar lying on its
side on a small wheeled frame, with a wooden lid at each end. The glass is shown
only by a few flat pale highlights on the curve of each jar; inside, many fireflies
as tiny flat lime-yellow dots on a dark violet ground, denser in the middle of each
jar, so the jars are the lightest shapes in the picture. Under each jar, on the track
and the terrace wall, a flat patch of pale lime where its light falls.

AROUND IT: calm and simple. Above the train, rice terraces climb the hill in long
curving steps, the water in the flooded fields reflecting the evening sky as flat
violet and pale lilac bands; below the train, more terraces step down. A few coconut
palms and a clump of bamboo stand along the terrace edges. Far away, a low
cone-shaped volcano and layered blue hills, paler as they go back. On the lower left,
one small Javanese farmhouse with a high tiled limasan roof and one lit window.
Fireflies drift over the fields as scattered tiny lime dots, thinning out away from
the train. The first stars as small cream dots in a deep violet-blue sky. Nothing
else.

COLOUR: violet-blue, deep indigo, lilac, lime yellow, rice green, dark green,
terracotta, cream.

COMPOSITION: one central subject in its setting; the setting is calm and simple so
the train stands out.

EXCLUDE: text, letters, numbers, signs, logos, signature, border, frame, human
figures, drivers, passengers, religious buildings, temples, stupas, Borobudur,
mosques, domes, a modern train, electric wires, a station, a tunnel, light bulbs,
fairy lights, string lights, lanterns, neon, glow, bloom, light halos, light rays,
sparkles, stars on the ground, cartoon smiles, photorealism, insects drawn large,
an erupting volcano, lava.
```

**Soát:** không quầng sáng quanh các lọ (sáng chỉ bằng mảng sơn phẳng); không người lái hay khách; không đền Borobudur; đầu máy trọn trong ô phải của hàng giữa.

---

## Bức 9: Chợ nổi trên mây / Market above the Clouds (10 mảnh)

Điều thật → điều lạ: chợ nổi miền Tây Nam Bộ, thuyền chở trái cây, mỗi thuyền treo hàng mẫu lên một cây sào cao (cây bẹo) để người mua nhìn từ xa biết thuyền bán gì; ở đây chợ nổi trên biển mây.

Khác bảng ở `2027.md`: **không có rái cá và chim bán hàng.** Con vật buôn bán là điều lạ thứ hai, trái luật "một điều lạ". Thay bằng: thuyền neo, không người, hàng chất đầy, vài con sáo và cò đậu mổ trái cây (việc hợp với chúng). Nếu muốn giữ rái cá bán hàng, đổi ý tưởng của bức thành "chợ của muông thú" và bỏ biển mây.

Ô cuối: ô giữa của hàng trên (x 30–66, y 0–33), chứa ngọn cây bẹo treo trái cây của thuyền lớn nhất.

```text
STYLE: a hand-painted mid-century picture-book illustration in gouache, in exactly
the style and surface of the reference image: bold, stylized, decorative shapes
designed by the illustrator, a limited palette of flat, opaque colours with cream
accents, visible dry-brush strokes inside every flat area, uneven hand-painted edges,
paper grain. Light is shown only with flat shapes of lighter opaque paint, never with
glow, bloom or soft gradients. Flattened, graphic perspective; depth only from
layered planes, further things paler and cooler. No camera effects, no realistic
lighting, no photographic detail. It must look invented and composed by an artist,
not traced from a photograph. Square, full-bleed, edge to edge, no border.

SCENE: midday on a floating market of the Mekong Delta in southern Vietnam, but the
wooden boats float on a calm sea of clouds high above the earth instead of on the
river. Everything in the picture belongs to this one place.

SUBJECT: a cluster of six wooden market boats moored close together in the middle of
the image, seen from slightly above, the largest in the centre, the others smaller
and paler further back. Each boat is a long dark-brown wooden hull with a curved
woven-bamboo roof over its stern, piled high with fruit of the Mekong Delta: green
pomelos, red rambutans, yellow mangoes, striped watermelons, pineapples, green
coconuts, bunches of bananas. On each boat stands one tall bamboo pole with a sample
of its fruit hung at the top, the way Mekong vendors show what they sell; the
largest boat's pole rises into the top third of the image, between one third and two
thirds of its width, a bunch of bananas, a pineapple and a pomelo tied at its top.
A few common mynas and one white egret perch on the boats, pecking at the fruit.
The boats are painted like the clouds: flat opaque shapes, dry-brush strokes, no
outlines.

AROUND IT: calm and simple. The boats sit in the clouds the way boats sit in water:
around each hull, small curling cloud crests like ripples, and a flat paler band
where the hull meets the cloud. The sea of clouds stretches to the horizon in soft
layered rows of rounded shapes, cream in front, pale pink and lilac further back.
A pale mint-blue sky with a high midday sun as a small flat cream disc, so the
shadows are short. Nothing else.

COLOUR: pastel pink, lilac, mint, pale sky blue, butter yellow, cream, warm brown,
fruit green, rambutan red.

COMPOSITION: one central subject in its setting; the setting is calm and simple so
the market stands out.

EXCLUDE: text, letters, numbers, signs, price tags, logos, signature, border, frame,
human figures, vendors, conical hats, animals selling, otters, religious buildings,
pagodas, temples, land, river banks, stilt houses, trees, palm trees, ropes between
the boats, engines, flags, painted eyes on the boats, cartoon smiles, photorealism,
glow, bloom, light rays, rainbows.
```

**Soát:** mỗi thuyền một cây bẹo, hàng mẫu trùng với hàng trên thuyền; không đất liền; không người; ngọn cây bẹo của thuyền lớn trọn trong ô giữa của hàng trên.

---

## Bức 10: Thị trấn trên lưng ốc / Snail Town (15 mảnh), ảnh mẫu của bộ

Đã chọn lần 3, đã sửa mắt. Prompt này chỉ dùng nếu phải gen lại: đã gộp lần sửa mắt và đoạn STYLE mới. Ô cuối: ô giữa của hàng thứ hai (x 36–66, y 25–50) cho đỉnh thị trấn, rồi ô chứa đầu ốc (tuỳ bố cục thật, định khi đặt khuôn).

```text
STYLE: a hand-painted mid-century picture-book illustration in gouache, in exactly
the style and surface of the reference image: bold, stylized, decorative shapes
designed by the illustrator, a limited palette of flat, opaque colours with cream
accents, visible dry-brush strokes inside every flat area, uneven hand-painted edges,
paper grain. Light is shown only with flat shapes of lighter opaque paint, never with
glow, bloom or soft gradients. Flattened, graphic perspective; depth only from
layered planes, further things paler and cooler. No camera effects, no realistic
lighting, no photographic detail. It must look invented and composed by an artist,
not traced from a photograph. Square, full-bleed, edge to edge, no border.

SCENE: a giant gentle snail carries a whole tiny town on its shell as it slowly
crosses a quiet mushroom forest after the rain, like a snail of an old European
fairy tale. Everything in the picture belongs to this one place.

SUBJECT: the snail is the one clear centre of the picture and fills about two thirds
of the frame. All the small things to discover are on its shell: crooked little
half-timbered houses with round windows and chimneys, stairways winding around the
spiral, washing lines, a water tower, potted plants, lanterns just lit, a shop with
a striped awning. The snail's long soft body glides over the ground. Its only eyes
are at the tips of its two long eye stalks, simple dark round dots; the head itself
is smooth, with no eye, no mouth and no face. The snail and its town are painted
exactly like the forest: flat opaque shapes, dry-brush strokes, no outlines.

AROUND IT: quiet and simple, so the snail stands out. A few large mushrooms framing
the edges, a calm rhythmic pattern of ferns and leaves with raindrops as small cream
dots, soft paler mushroom shapes in the distance, one small frog. Nothing else.

COLOUR: moss green, deep forest green, warm brown, vermilion, ochre, lamp yellow,
dusty blue, cream. The surroundings in fewer, calmer colours than the snail.

COMPOSITION: a clear hierarchy: one central subject that is itself full of small
things to discover; calm surroundings with pattern and one or two small elements,
room for the eye to rest. Every area still has pattern or texture to look at, no
blank regions.

EXCLUDE: text, letters, numbers, signs, logos, signature, border, frame, human
figures, religious buildings, churches, towers with bells, cartoon smiles, a face on
the snail's head, extra eyes, a mouth, photorealism, crowded background, many small
animals, glow, bloom, light rays.
```

---

## Bức 11: Nhà ga của chim di cư / The Migration Station (15 mảnh)

Điều thật → điều lạ: chim di cư dừng chân nghỉ ở những cây lớn; ở đây cây đa cổ thụ là một nhà ga, các tổ là sân ga, chim chờ chuyến bay tiếp theo với hành lý nhỏ. Vùng: vùng quê Rajasthan, tây bắc Ấn Độ, đầu thu, khi sếu Demoiselle, ngỗng đầu sọc và sáo hồng bay qua về phương nam. Đồ của nhà ga lấy từ ga xe lửa nông thôn Ấn Độ (chuông đồng, cột tín hiệu cánh tay, ghế băng, rương sắt sơn, bọc vải), không có chữ hay mặt đồng hồ. Ô cuối: ô giữa của hàng thứ hai (x 36–66, y 25–50), chứa sân ga chính với cái chuông.

```text
STYLE: a hand-painted mid-century picture-book illustration in gouache, in exactly
the style and surface of the reference image: bold, stylized, decorative shapes
designed by the illustrator, a limited palette of flat, opaque colours with cream
accents, visible dry-brush strokes inside every flat area, uneven hand-painted edges,
paper grain. Light is shown only with flat shapes of lighter opaque paint, never with
glow, bloom or soft gradients. Flattened, graphic perspective; depth only from
layered planes, further things paler and cooler. No camera effects, no realistic
lighting, no photographic detail. It must look invented and composed by an artist,
not traced from a photograph. Square, full-bleed, edge to edge, no border.

SCENE: a late autumn afternoon in the dry countryside of Rajasthan in north-western
India, when migrating birds pass through on their way south. A huge old banyan tree
standing alone in the fields has become a little railway station for the birds:
they wait on its branches with their luggage for the next flight south. Everything
in the picture belongs to this one place and season.

SUBJECT: the banyan is the one clear centre and fills about two thirds of the frame:
a wide dome of dark green leaves, a thick grey trunk and many hanging aerial roots
that reach the ground like the pillars of a station hall. All the small things to
discover are in the tree: along the big branches, platforms made of woven twigs with
neat edges, each one a nest-platform; little wooden benches; a small brass bell
hanging under a twig roof on the main platform near the centre of the image; a
red-and-white railway signal arm on a thin pole at the top of the crown; rope-and-twig
footbridges between the branches; a small hollow in the trunk with a tiny ticket
window and no writing. Waiting on the platforms: a group of demoiselle cranes
(grey, with black necks and a white plume behind the eye), bar-headed geese (pale
grey, two black bars on a white head) and a flock of rosy starlings (pink and black),
each with a tiny luggage of its own: small painted tin trunks in blue, red and
green, cloth bundles tied with a knot, little woven baskets. Every bird has one simple
round dark eye and no smile. The tree and the birds are painted exactly like the
fields: flat opaque shapes, dry-brush strokes, no outlines.

AROUND IT: calm and simple, with room for the eye to rest. Flat dry fields of golden
stubble and pale ochre earth in wide bands, a few small khejri trees far away, low
pale hills on the horizon. In the sky to the upper left, one V of cranes already
leaving toward the south, small and pale. A warm late-afternoon sun on the right as a
flat pale-gold disc with a clean edge, so the right side of the tree carries flat
warm light and long shadows fall to the left. A few thin flat clouds.

COLOUR: banyan green, deep green, warm grey, golden ochre, sand, rose pink, brick red,
turquoise, cream, pale sky blue.

COMPOSITION: a clear hierarchy: one central subject that is itself full of small
things to discover; calm surroundings with pattern and one or two small elements,
room for the eye to rest. Every area still has pattern or texture to look at, no
blank regions.

EXCLUDE: text, letters, numbers, clock faces, timetables, signs, logos, signature,
border, frame, human figures, religious buildings, shrines, temples, idols, red
threads tied on the tree, flags, trains, rail tracks, peacocks, monkeys, elephants,
parrots, palm trees, birds wearing clothes or hats, birds holding luggage in wings
like hands, cartoon smiles, photorealism, human eyes, glow, halo around the sun,
bloom, light rays.
```

**Soát:** cây đa có rễ phụ thả xuống, không giống cây thường; không chỉ đỏ, không bàn thờ (cây đa ở Ấn Độ hay gắn với tín ngưỡng); chim không mặc đồ, hành lý đặt cạnh chân; chuông trọn trong ô giữa của hàng thứ hai.

---

## Bức 12: Đêm trở về / The Night Everyone Came Home (15 mảnh)

Điều thật → điều lạ: cả bộ là những chuyến đi; đêm trăng tròn cuối năm, mọi chuyến đi cùng về một bến. Bức duy nhất được trộn vùng, vì trộn là ý tưởng. AI khó vẽ lại 11 chủ thể cho giống: nên gen bức nền (sông, bến, trăng) trước, rồi thêm từng chủ thể bằng sửa vùng, mỗi lần một vật, lấy chính bức đó làm ảnh tham chiếu. Prompt dưới đây là bản gen một lần, để thử bố cục. Ô cuối: ô giữa của hàng thứ ba (x 25–52, y 50–75), chứa bến đèn lồng.

```text
STYLE: a hand-painted mid-century picture-book illustration in gouache, in exactly
the style and surface of the reference image: bold, stylized, decorative shapes
designed by the illustrator, a limited palette of flat, opaque colours with cream
accents, visible dry-brush strokes inside every flat area, uneven hand-painted edges,
paper grain. Light is shown only with flat shapes of lighter opaque paint, never with
glow, bloom or soft gradients. Flattened, graphic perspective; depth only from
layered planes, further things paler and cooler. No camera effects, no realistic
lighting, no photographic detail. It must look invented and composed by an artist,
not traced from a photograph. Square, full-bleed, edge to edge, no border.

SCENE: a full-moon night at the end of the year. A wide calm river winds from the
far distance down to a small wooden landing in the foreground, and every strange
traveller of the year is coming home along it, in one slow, quiet procession toward
the landing.

SUBJECT: the river and its procession are the one clear centre. The landing is a
simple wooden jetty with a row of round paper lanterns painted as flat orange
shapes, a little left of the centre and just below the middle of the image. Coming
toward it along the river, from the distance to the front: a giant snail carrying
its tiny town along the river bank; a small old steam train whose carriages are
glass jars of fireflies, crossing a low bridge far back; a cluster of wooden market
boats piled with fruit; a camel carrying a small oasis with date palms, walking along
the bank; a giant sea turtle with a small island and a white lighthouse on its back,
its lantern lit as a flat yellow shape; a round lotus leaf carrying a frog with a
punting pole; a red-and-cream koi swimming in front, near the landing. In the sky
above the river, smaller: a gentle whale with a pale-cyan spotted back; a small
thatched farmhouse hanging from five red-crowned cranes; a round clay teapot under
its own round steam cloud; a V of migrating birds. Each traveller is small and
simple, painted as flat opaque shapes, and none overlaps another.

AROUND IT: calm and simple. Low dark hills on both sides, paler and bluer as they go
back. A large full moon in the upper right as a flat cream disc with a clean edge,
its reflection on the river as flat broken cream bands. The lanterns' reflections
fall straight down below the jetty as flat orange bands. Stars as small cream dots.

COLOUR: night blue, deep indigo, slate blue, lantern orange, moon cream, pale cyan,
koi red, soft gold.

COMPOSITION: a clear hierarchy: one central subject that is itself full of small
things to discover; calm surroundings with pattern and one or two small elements,
room for the eye to rest. Every area still has pattern or texture to look at, no
blank regions.

EXCLUDE: text, letters, numbers, signs, logos, signature, border, frame, human
figures, religious buildings, pagodas, temples, churches, fireworks, balloons,
cars, aeroplanes, modern ships, travellers that overlap, cartoon smiles,
photorealism, human eyes, glow, halo around the moon, bloom, light rays.
```

**Soát:** mỗi vật nhận ra được là chủ thể của bức nào; không vật nào đè lên vật khác; bến đèn lồng trọn trong ô giữa của hàng thứ ba; nhìn tổng thể vẫn tĩnh, không chật.
