extends RefCounted
# Small original pictograms shared by the HUD, the queue and ground markings.
# Render each once at high resolution. No external fonts or image downloads.
var cache={}
const SHAPES={
 "rail": '<rect x="8" y="12" width="29" height="33" rx="4" fill="#e24b32"/><rect x="4" y="7" width="36" height="8" rx="3" fill="#ffc951"/><rect x="14" y="19" width="15" height="12" rx="2" fill="#ffefc9"/><path d="M44 31L40 12H56L51 31" fill="#2e8786"/><rect x="32" y="27" width="24" height="18" rx="5" fill="#53b5a7"/><path d="M5 43H55L61 53H4Z" fill="#ffbc48"/><circle cx="20" cy="49" r="10" fill="#ee7941"/><circle cx="46" cy="51" r="7" fill="#ee7941"/><path d="M20 49L46 51" stroke="#fff4ca" stroke-width="4"/>',
 "map": '<path d="M4 13L22 5L42 13L60 6V50L42 58L22 50L4 58Z" fill="#fce1a2"/><path d="M6 15L21 8V47L6 54Z" stroke="none" fill="#78cd87"/><path d="M42 15L58 9V48L42 55Z" fill="#83ceca" stroke="none"/><path d="M22 6V49M42 15V57" fill="none" stroke-width="2"/><path d="M15 36C0 24 17 8 27 20C33 27 22 38 18 41Z" fill="#fb6345"/><circle cx="18" cy="25" r="4" fill="white" stroke="none"/><path d="M30 40L46 31M31 30L44 42" fill="none" stroke="#d75033" stroke-width="5"/>',
 "parcel": '<path d="M5 18L31 6L59 18V47L32 60L5 47Z" fill="#d59345"/><path d="M5 18L31 6L59 18L32 32Z" fill="#ffcf75"/><path d="M32 32V60M18 12L46 25V37" fill="none" stroke="#ffe9a0" stroke-width="6"/>',
 "haul": '<path d="M4 15H35V36H4Z" fill="#fff2ca"/><path d="M3 36H35V18H48L60 34V47H3Z" fill="#f16447"/><path d="M40 23H47L55 34H40Z" fill="#94e3ea"/><circle cx="15" cy="48" r="8" fill="#4d6572"/><circle cx="48" cy="48" r="8" fill="#4d6572"/><path d="M12 48H17M45 48H50" stroke="#ffd059"/>',
 "press": '<path d="M10 5H54L44 24H20Z" fill="#fb6c43"/><path d="M12 55V24H52V55Z" fill="#ffcd57"/><circle cx="32" cy="39" r="10" fill="#278c87"/><circle cx="32" cy="39" r="3" fill="#fff6d3"/><path d="M6 56H58" stroke-width="6"/>',
 "boots": '<path d="M13 6H39V29L56 39Q61 42 60 53H7V40L13 29Z" fill="#cb8549"/><path d="M9 47H58V55H7Z" fill="#f1ba60"/><path d="M24 15H39M24 24H39M33 34L39 29" stroke="#ffe3ad"/>',
 "berry": '<circle cx="20" cy="38" r="15" fill="#637cef"/><circle cx="44" cy="39" r="14" fill="#7661d5"/><circle cx="33" cy="24" r="15" fill="#7d8cf8"/><path d="M22 19L32 25L42 19L34 29Z" fill="#435592"/>',
 "apple": '<path d="M32 21C3 3 -4 46 20 56Q30 60 34 55Q52 63 58 36C62 22 50 9 32 21Z" fill="#f15541"/><path d="M31 21L28 8M28 12Q40 -3 50 9Q45 19 28 12" fill="#88d956"/><path d="M15 34Q15 26 21 26" stroke="#ffe3ae" fill="none" stroke-width="5"/>',
 "grape": '<path d="M26 23Q8 12 15 5Q27 3 31 13L46 5L38 21" fill="#96ce4d"/><g fill="#ab67dd"><circle cx="16" cy="23" r="10"/><circle cx="47" cy="23" r="9"/><circle cx="32" cy="25" r="10"/><circle cx="23" cy="39" r="10"/><circle cx="42" cy="40" r="10"/><circle cx="32" cy="52" r="9"/></g>',
 "sunflower": '<path d="M32 3L40 13L53 9L52 23L61 32L51 41L53 54L40 52L32 62L24 51L10 54L12 40L3 32L13 24L11 10L25 13Z" fill="#ffd02f"/><circle cx="32" cy="32" r="14" fill="#995128"/>',
 "pumpkin": '<path d="M28 23Q29 11 23 6L35 5L37 20Z" fill="#a7ce47"/><g fill="#f58d29"><ellipse cx="19" cy="36" rx="15" ry="19"/><ellipse cx="45" cy="36" rx="15" ry="19"/><ellipse cx="32" cy="37" rx="13" ry="21"/></g>',
 "lavender": '<path d="M30 60L17 29M29 57L39 18M31 58L51 33" fill="none" stroke="#87ac3b" stroke-width="6"/><g fill="#b681ec"><ellipse cx="15" cy="25" rx="7" ry="15" transform="rotate(-18 15 25)"/><ellipse cx="36" cy="18" rx="7" ry="15" transform="rotate(18 36 18)"/><ellipse cx="49" cy="29" rx="7" ry="15" transform="rotate(35 49 29)"/></g>',
 "pear": '<path d="M32 17L26 6L33 4L37 19" fill="#a97546"/><path d="M19 29C24 8 42 10 45 29C64 48 43 59 31 59C12 59 1 42 19 29Z" fill="#c6db43"/><path d="M33 15Q45 -2 56 9Q53 21 33 15" fill="#5cae36"/>',
 "cotton": '<path d="M8 39L34 60L57 38L32 28Z" fill="#98a944"/><g fill="#fffcf4"><circle cx="20" cy="33" r="15"/><circle cx="46" cy="33" r="15"/><circle cx="32" cy="19" r="14"/><circle cx="33" cy="37" r="13"/></g>',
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
  var alias={"deed":"map","manager":"worker","reach":"wheat","quality":"sunflower","express":"haul","home_bank":"cash","bank":"cash","water":"irrigation","shop":"seller","feed":"press","belt":"parcel","land":"region"}
  var symbol=SHAPES.get(alias.get(id,id),SHAPES.farm)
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
