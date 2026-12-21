extends RefCounted
# Small original pictograms shared by the HUD, the queue and ground markings.
# Render each once at high resolution. No external fonts or image downloads.
var cache={}
const SHAPES={
 "cash": '<g transform="rotate(-9 32 32)"><rect x="4" y="19" width="56" height="35" rx="5" fill="#39a260"/><rect x="4" y="12" width="56" height="34" rx="5" fill="#81ed76"/><path d="M11 22 Q16 22 16 18 H48 Q48 22 53 22 V36 Q48 36 48 40 H16 Q16 36 11 36Z" fill="#33ac66" stroke="#caff95" stroke-width="2"/><circle cx="32" cy="29" r="10" fill="#f5ffaf" stroke="#176442" stroke-width="2"/><path d="M32 24v10" fill="none" stroke-width="4"/></g>',
 "capacity": '<path d="M23 15V11C23 4 41 4 41 11V15" fill="none" stroke-width="6"/><rect x="8" y="23" width="48" height="34" rx="6" fill="#b94d27"/><rect x="12" y="12" width="40" height="46" rx="10" fill="#ffb451"/><path d="M12 24Q28 34 52 24V20Q52 12 40 12H24Q12 12 12 20Z" fill="#ffe49b"/><rect x="19" y="34" width="26" height="17" rx="5" fill="#e27232"/><path d="M32 37v10M27 42h10" stroke="#fff5c6" stroke-width="4"/>',
 "farm": '<path d="M8 30L31 9L56 30V56H8Z" fill="#ed6945"/><path d="M4 29L15 14L32 6L49 14L60 29L54 32L44 20L32 14L20 20L10 32Z" fill="#fff5d8"/><path d="M19 55V31H45V55Z" fill="#a6382c" stroke="#fff2d5"/><path d="M19 32L45 55M45 32L19 55" stroke="#fff2d5"/><path d="M26 22H38" stroke="#fff2d5" stroke-width="4"/>',
 "settings": '<path d="M27 5H37L39 12L46 15L52 12L59 22L54 28V36L59 42L52 52L45 49L39 52L37 59H27L25 52L18 49L12 52L5 42L10 36V28L5 22L12 12L18 15L25 12Z" fill="#3b7773"/><circle cx="32" cy="32" r="11" fill="#fff5d8"/>',
 "corn": '<g transform="rotate(28 32 32)"><rect x="19" y="4" width="26" height="48" rx="13" fill="#ffce3a"/><path d="M21 16H43M20 24H43M21 32H44M28 8V39M36 8V39" stroke="#e49513" stroke-width="2"/><path d="M30 59Q11 53 10 26Q30 31 34 53Q37 33 52 23Q51 47 35 59Z" fill="#75cb4c"/></g>',
 "wheat": '<g transform="rotate(24 32 32)"><path d="M32 60V16" stroke="#fff1a3" stroke-width="5"/><path d="M32 49Q14 46 13 31Q28 31 32 43Q36 30 51 31Q50 46 32 49ZM32 32Q15 29 15 14Q30 15 32 27Q36 14 49 14Q48 29 32 32ZM32 22Q20 15 32 3Q44 15 32 22Z" fill="#ffca47"/></g>',
 "flour": '<path d="M20 16L16 7Q22 4 32 8Q42 4 48 7L44 16Q56 39 54 53Q49 60 32 58Q15 60 10 53Q8 39 20 16Z" fill="#fff6d6"/><path d="M18 17H46" stroke="#e96940" stroke-width="6"/><circle cx="32" cy="37" r="11" fill="#ffc147"/><path d="M32 43V32M28 35L32 38L36 35" fill="none"/>',
 "carrot": '<g transform="rotate(36 32 32)"><path d="M30 22Q12 10 20 6Q27 3 31 15Q34 2 41 4Q50 10 36 22Z" fill="#8cd14f"/><path d="M16 27Q13 16 31 16Q49 16 48 26Q43 43 32 60Q21 50 16 27Z" fill="#ff8a32"/><path d="M19 29H28M39 37H44M25 44H31" stroke="#c04a24"/></g>',
 "tomato": '<circle cx="32" cy="35" r="24" fill="#ff5841"/><path d="M32 15L30 6H36V15L50 16L40 22L44 30L32 24L21 30L24 21L14 15Z" fill="#7bc24c"/><path d="M16 39Q15 34 19 31" stroke="#ffbda1" stroke-width="5"/>',
 "worker": '<path d="M8 57Q8 33 32 33Q56 33 56 57Z" fill="#5ebbc8"/><ellipse cx="32" cy="25" rx="15" ry="16" fill="#ffe4b3"/><path d="M9 23L16 18Q18 5 32 5Q47 5 48 18L56 23Q34 29 9 23Z" fill="#ffbd3e"/><path d="M21 40V55M43 40V55" stroke="#fff4d7" stroke-width="5"/>',
 "seller": '<path d="M8 28H56V55H8Z" fill="#fff2cc"/><path d="M11 10H53L61 26Q54 37 46 27Q39 37 32 27Q25 37 18 27Q10 37 3 26Z" fill="#f56c4b"/><path d="M22 11L18 25H29L30 11M42 11L46 25H35L34 11" fill="#fff1ce" stroke="none"/><path d="M17 55V39H29V55M37 39H49V47H37Z" fill="#33998e"/>',
 "tractor": '<path d="M12 41H57V26H39V10H15V20H33V30H12Z" fill="#f47045"/><path d="M49 25V15H53" fill="none" stroke-width="5"/><circle cx="19" cy="42" r="15" fill="#244b53"/><circle cx="19" cy="42" r="7" fill="#ffe59e"/><circle cx="49" cy="47" r="10" fill="#244b53"/><circle cx="49" cy="47" r="5" fill="#ffe59e"/>',
 "region": '<path d="M3 46L31 32L61 46L33 60Z" fill="#b66432"/><path d="M3 41L31 27L61 41L33 55Z" fill="#9dd74a"/><path d="M32 41V20" fill="none" stroke-width="5"/><path d="M32 31Q7 32 8 10Q32 10 32 31ZM32 22Q32 5 56 4Q56 25 32 22Z" fill="#69bf4e"/>',
 "irrigation": '<path d="M32 4Q12 27 12 39A20 20 0 0 0 52 39Q52 27 32 4Z" fill="#52d9fb"/><path d="M21 38Q20 46 29 49" stroke="white" stroke-width="5" fill="none"/>',
 "mill_speed": '<path d="M28 8L33 27L51 8L59 19L38 32L57 50L45 58L32 38L14 56L5 44L26 32L7 15Z" fill="#ffe696"/><circle cx="32" cy="32" r="8" fill="#ee7143"/>',
 "pallet": '<rect x="6" y="26" width="52" height="31" rx="4" fill="#efac5a"/><path d="M8 37H56M8 48H56M19 26V57M45 26V57" stroke-width="4"/><path d="M32 27V5M22 15L32 5L42 15" fill="none" stroke="#ffeed2" stroke-width="6"/>',
 "arrow": '<path d="M24 56Q20 56 20 51V31H10Q4 31 9 25L28 5Q32 1 36 5L55 25Q60 31 54 31H44V51Q44 56 40 56Z" fill="#3fe8e2" stroke-width="4"/><path d="M15 25L32 9L49 25" fill="none" stroke="#c1ffed" stroke-width="4"/>'
}

func get_icon(id:String)->Texture2D:
 if not cache.has(id):
  var symbol=SHAPES.get(id,SHAPES.farm)
  if id=="greengrocer":
   symbol=SHAPES.seller.replace("#f56c4b","#6bb460")+'<g transform="translate(31 32) scale(.5)">'+SHAPES.tomato+'</g>'
  if id=="crew":
   symbol='<g transform="translate(-2 3) scale(.84)">'+SHAPES.worker+'</g><path d="M49 5V25M39 15H59" stroke="#fff6c7" stroke-width="8"/>'
  var xml='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 64 64"><g stroke="#173d39" stroke-linejoin="round" stroke-linecap="round" stroke-width="3.5">'+symbol+'</g></svg>'
  var src=Image.new()
  if src.load_svg_from_string(xml)!=OK: push_error("Invalid FarmForge icon "+id)
  src.generate_mipmaps()
  cache[id]=ImageTexture.create_from_image(src)
 return cache[id]
