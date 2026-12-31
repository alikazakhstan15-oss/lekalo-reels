class_name GameMap extends Node3D
## Карта строится из клеток 2×2 м. Меш и навмеш запекаются tools/bake.gd в res://nav.

const C := 2.0
const RAMP_H := 1.2
const VC := 3.0
const T := "res://assets/tex/"
const TEX := {
	"canvas":["canvas",2.4],"frond":["",1.0],"win":["win",1.0],"door":["door",1.0],"trim":["dirty_concrete",2.6],
	"sblk":["sblk",3.6],"wplas":["wplas",5.2],"dconc":["dconc",5.6],
	"plA":["damaged_plaster",3.4],"plB":["concrete_wall_003",4.0],"plC":["painted_plaster_wall",3.4],"brick":["brick_wall_001",2.6],
	"conc":["dirty_concrete",4.0],"cobble":["cobblestone_floor_04",2.6],"herr":["herringbone_pavement",2.4],"asph":["asphalt_02",4.0],
	"tile":["terracotta_floor_tiles",2.0],"wood":["brown_planks_03",1.6],"corr":["corrugated_iron",2.2],"shut":["rusty_metal_shutter",2.4],
	"plate":["metal_plate",1.5],"stuc":["plaster",3.6],"sand":["dirt",4.5],"pave":["paving",3.0],"slab":["concrete_floor_worn_001",3.0],"flat":["",1.0],"glass":["",1.0],"glow":["",1.0]}

## fill: [x, z, w, h, символ] — вырезаем проходы и ставим предметы
const DATA := {
"bazar": {"size":[50,42],"wall":["wplas","sblk","plB"],"tint":[Color(1.42,1.32,1.16),Color(1.38,1.28,1.14),Color(1.02,.96,.86)],"hmin":8.0,"hvar":3.0,
	"floor":"sand","floor2":"pave","ftint":Color(.78,.86,1.02),"f2tint":Color(1.55,1.42,1.24),"inner":"tile","itint":Color(1.5,1.3,1.1),
	"sky":[Color(0.30,0.42,0.56),Color(0.78,0.73,0.64)],"sun":[Vector3(-0.88,0.62,0),Color(1,0.92,0.76),0.98],"amb":[Color(0.72,0.77,0.9),0.62],"fog":[Color(0.9,0.82,0.68),0.003],
	"fill":[
	# двор атаки, подходы слева и справа
	[18,35,16,5,","],[3,34,15,4,"."],[34,34,14,4,"."],[20,33,11,2,","],
	# точка A: площадь, длинный подъём, дворец с балконом
	[33,3,14,11,","],[41,14,6,20,"."],[40,14,1,4,"."],[35,14,6,1,","],[35,15,5,3,"p"],[36,14,3,1,"v"],[36,18,2,1,"^"],[36,19,2,1,"d"],[35,20,5,9,"r"],[36,29,2,1,"d"],[35,30,6,4,"."],
	# двор защиты и арка на A
	[19,2,12,6,","],[31,4,2,4,"a"],
	# мид, проход защиты, коннектор на A, ниши
	[22,12,7,20,"."],[22,32,7,1,"a"],[24,8,3,4,"r"],[24,8,3,1,"d"],[24,11,3,1,"d"],[30,9,3,8,","],[33,9,1,2,"#"],[29,13,1,3,"a"],[29,23,3,4,"."],[18,27,4,4,"."],
	# снайперская комната с окном на мид
	[17,12,4,6,"r"],[21,14,1,2,"w"],[19,8,2,4,"r"],[19,8,2,1,"d"],[15,13,2,3,"r"],[15,13,1,3,"d"],
	# точка B: двор, рынок, квартиры, подземный ход
	[3,3,12,13,","],[15,4,4,3,"r"],[15,4,1,3,"d"],[18,4,1,3,"d"],[4,16,5,2,"."],[5,18,2,1,"d"],[4,19,6,14,"r"],[6,33,2,1,"d"],[9,22,13,3,"r"],[21,22,1,3,"d"],[12,16,2,6,"r"],[12,16,2,1,"d"],
	[41,26,6,1,"a"],[41,19,2,1,"#"],[45,30,2,1,"#"],[22,19,7,1,"a"],[22,28,2,1,"#"],[27,18,2,1,"#"],[33,13,2,1,"#"],[44,13,3,1,"#"],[9,3,1,3,"#"],[3,9,2,1,"#"],[12,15,3,1,"#"],[25,33,2,2,"#"],
	# укрытия: A
	[37,6,2,1,"O"],[39,6,1,1,"o"],[37,7,1,1,"o"],[42,9,1,1,"O"],[42,10,1,1,"o"],[43,9,1,1,"o"],[45,4,1,1,"t"],[34,12,1,1,"o"],[39,11,2,1,"n"],[35,3,1,1,"O"],[43,5,2,1,"b"],[46,12,1,1,"t"],[33,3,1,1,"y"],[34,7,1,1,"b"],[39,16,1,1,"P"],
	[41,20,1,1,"o"],[41,21,1,1,"O"],[45,24,2,1,"n"],[46,17,1,1,"O"],[45,17,1,1,"o"],[41,28,2,1,"b"],[46,31,1,1,"O"],[41,33,1,1,"y"],[35,22,1,1,"o"],[39,26,1,1,"O"],[39,20,1,1,"t"],[35,30,1,1,"t"],[40,31,1,1,"o"],
	# мид
	[24,20,1,1,"O"],[25,20,1,1,"o"],[24,21,1,1,"o"],[28,16,1,1,"o"],[28,17,1,1,"O"],[22,25,2,1,"b"],[26,27,2,1,"n"],[28,21,1,1,"t"],[22,30,1,1,"s"],[25,14,1,1,"o"],[31,23,1,1,"O"],[31,26,1,1,"o"],[18,27,1,1,"t"],[18,30,1,1,"O"],[19,30,1,1,"o"],
	[31,12,1,1,"o"],[32,16,1,1,"O"],[30,9,1,1,"y"],[30,16,1,1,"t"],
	# двор защиты
	[19,2,1,1,"y"],[30,2,1,1,"y"],[22,3,2,1,"n"],[29,7,1,1,"o"],[22,7,1,1,"s"],[27,3,1,1,"o"],[17,17,1,1,"o"],[20,12,1,1,"t"],
	# B
	[7,7,1,1,"O"],[8,7,1,1,"o"],[7,8,1,1,"o"],[9,10,2,1,"n"],[11,4,1,1,"t"],[3,11,1,1,"O"],[3,12,1,1,"o"],[13,8,1,2,"b"],[14,11,1,1,"o"],[9,13,1,1,"O"],[8,13,1,1,"o"],[3,3,1,1,"y"],[11,14,1,1,"s"],[5,14,2,1,"b"],[4,6,1,1,"o"],[14,3,1,1,"O"],
	[7,27,1,1,"o"],[4,23,1,1,"o"],[9,30,1,1,"O"],[14,24,1,1,"o"],[4,31,1,1,"t"],[17,22,1,1,"t"],[9,20,1,1,"t"],
	# двор атаки
	[11,35,2,1,"n"],[4,37,1,1,"O"],[9,37,1,1,"o"],[16,34,1,1,"y"],[18,39,1,1,"y"],[33,39,1,1,"y"],[36,37,1,1,"o"],[44,34,1,1,"O"],[39,36,2,1,"s"],[30,34,1,1,"s"],[20,33,1,1,"t"],[46,36,1,1,"t"],
	[37,10,1,1,"y"],[44,7,1,1,"s"],[6,11,1,1,"s"],[10,6,1,1,"y"],[21,35,1,1,"t"],[30,36,1,1,"o"],[26,24,1,1,"s"],[25,3,1,1,"y"],[43,22,1,1,"t"],[42,31,1,1,"s"],[12,10,1,1,"t"],[41,12,1,1,"b"],[8,36,1,1,"s"],[37,35,1,1,"y"]],
	"sails":[[33,6,5,4,6.2,Color(.40,.36,.27)],[22,16,7,3,5.6,Color(.27,.29,.22)],[3,6,5,4,6.0,Color(.47,.42,.32)],[22,4,5,3,6.4,Color(.36,.30,.22)],[41,24,6,3,5.8,Color(.27,.29,.22)],[23,35,5,3,6.2,Color(.47,.42,.32)]],
	"sites":[["A",[35,5,8,6]],["B",[5,5,7,7]]],
	"spawns":[[[21,37],[23,37],[25,37],[27,37],[29,37],[22,38],[26,38],[28,38]],[[21,5],[23,5],[25,5],[27,5],[29,5],[22,6],[26,6],[28,6]]],
	"holds":[[[45,9],[36,4],[41,7],[34,5],[31,10],[36,16]],[[12,4],[4,10],[13,12],[4,14],[10,8],[16,14]]],
	"routes":[[[[38,35],[44,32],[44,22],[43,13]],[[37,33],[37,27],[37,21],[37,16]],[[25,30],[26,22],[27,14],[31,14]]],[[[7,35],[7,30],[6,21],[6,16]],[[25,30],[24,23],[15,23],[13,19],[13,17]],[[24,28],[23,23],[8,23],[6,16]]]],
	"mids":[[25,17],[25,10],[19,14],[31,14]],"dm":[[44,36],[4,35],[25,24],[14,22],[44,19],[37,24],[45,6],[5,4],[17,5],[31,11],[7,21],[24,37],[25,5],[19,16],[20,29]]},
"dune": {"size":[52,52],"wall":["sblk","wplas","sblk"],"tint":[Color(1.28,1.16,.98),Color(1.2,1.08,.92),Color(1.1,1.02,.92)],"hmin":8.0,"hvar":3.5,
	"floor":"sand","floor2":"pave","ftint":Color(.84,.88,.98),"f2tint":Color(1.5,1.38,1.2),"inner":"slab","itint":Color(1.9,1.65,1.35),
	"sky":[Color(0.27,0.40,0.56),Color(0.80,0.74,0.63)],"sun":[Vector3(-0.92,0.75,0),Color(1,0.92,0.76),1.0],"amb":[Color(0.72,0.77,0.9),0.62],"fog":[Color(0.92,0.84,0.68),0.0028],
	"fill":[
	# двор атаки, выходы: туннели, спуск в мид, длинная
	[16,44,18,6,","],[13,37,5,7,"."],[13,43,3,1,"."],[24,39,3,5,"."],[24,39,3,1,"a"],[34,43,7,4,"."],[32,37,3,6,"."],[32,40,3,1,"a"],
	# двери длинной: дом с двумя проходами и поворотом
	[36,36,6,7,"r"],[37,42,2,1,"d"],[42,37,1,2,"d"],[38,39,2,1,"#"],
	# длинная и яма
	[43,12,6,30,"."],[43,30,1,4,"#"],[43,22,1,3,"#"],[48,16,1,4,"#"],[43,12,6,1,"a"],
	# точка A: помост, низ, задний проход
	[33,2,16,10,","],[33,4,7,9,"p"],[40,6,1,3,"<"],[29,2,4,2,","],[31,2,1,2,"a"],[29,8,3,3,","],[32,8,1,3,">"],
	# двор защиты и мид со стороны защиты
	[20,3,9,9,","],[19,12,10,5,"."],[19,17,11,1,"#"],[24,17,2,1,"d"],
	# мид
	[23,18,6,17,"."],[20,34,12,5,"."],[23,30,1,2,"#"],[23,20,1,3,"#"],[23,35,9,1,"."],
	# шорт: подъём, балкон над мидом, поворот к A
	[29,33,2,1,"^"],[29,19,3,14,"p"],[32,19,4,3,"p"],[33,13,3,6,"p"],[33,16,3,1,"p"],
	# точка B, двери, окно
	[4,4,12,14,","],[16,8,4,3,"."],[17,8,1,3,"d"],[16,13,4,3,"r"],[16,14,1,1,"w"],[19,14,1,2,"d"],[4,4,4,3,"p"],[4,7,2,1,"^"],
	# туннели: верхний зал, выход на B, нижний ход в мид
	[5,22,7,9,"r"],[7,18,3,4,"r"],[7,18,3,1,"d"],[6,31,3,1,"d"],[3,32,15,5,"."],[12,26,11,3,"r"],[22,26,1,3,"d"],[17,24,3,2,"r"],
	# укрытия: A
	[35,5,2,1,"O"],[37,5,1,1,"P"],[34,8,1,1,"P"],[38,10,1,1,"P"],[36,8,1,1,"P"],[42,4,2,1,"n"],[46,8,1,1,"O"],[45,8,1,1,"o"],[41,10,1,1,"o"],[48,3,1,1,"t"],[37,2,1,1,"o"],[33,3,1,1,"b"],[47,11,1,1,"t"],
	# длинная
	[45,19,1,1,"o"],[44,16,1,1,"O"],[43,27,1,1,"O"],[44,27,1,1,"o"],[46,33,2,1,"n"],[48,25,1,1,"t"],[44,38,3,1,"b"],[48,40,1,1,"O"],[47,40,1,1,"o"],[43,40,1,1,"t"],[43,35,1,1,"o"],[36,38,1,1,"o"],[41,41,1,1,"t"],[40,36,1,1,"O"],
	# мид и шорт
	[27,28,1,1,"O"],[28,28,1,1,"o"],[23,25,1,1,"o"],[28,21,1,1,"O"],[24,19,1,1,"o"],[26,33,1,1,"b"],[21,37,1,1,"O"],[22,37,1,1,"o"],[30,37,1,1,"t"],[20,34,1,1,"t"],[31,24,1,1,"P"],[29,29,1,1,"P"],[34,19,1,1,"P"],[33,14,1,1,"P"],
	[20,13,1,1,"O"],[20,16,1,1,"t"],[27,14,2,1,"n"],[23,15,1,1,"o"],
	# двор защиты
	[20,3,1,1,"y"],[28,5,1,1,"y"],[23,4,2,1,"n"],[21,10,1,1,"o"],[27,10,1,1,"O"],[30,10,1,1,"o"],
	# B
	[9,8,1,1,"O"],[10,8,1,1,"o"],[9,9,1,1,"o"],[12,5,2,1,"n"],[14,11,1,1,"O"],[15,12,1,1,"o"],[5,12,1,1,"O"],[5,13,1,1,"o"],[11,15,2,1,"b"],[4,16,1,1,"t"],[6,5,1,1,"P"],[15,16,1,1,"s"],[13,8,1,1,"b"],[8,13,1,1,"o"],[18,10,1,1,"o"],
	# туннели
	[8,25,1,1,"O"],[9,25,1,1,"o"],[5,29,1,1,"t"],[11,22,1,1,"o"],[15,28,1,1,"o"],[18,24,1,1,"t"],[20,26,1,1,"o"],
	# двор атаки
	[4,33,1,1,"O"],[5,33,1,1,"o"],[11,35,2,1,"n"],[14,41,1,1,"o"],[16,49,1,1,"y"],[33,49,1,1,"y"],[18,45,2,1,"n"],[30,45,1,1,"O"],[31,45,1,1,"o"],[27,47,1,1,"s"],[22,46,1,1,"s"],[40,46,1,1,"t"],[38,44,1,1,"o"],[33,38,1,1,"o"],[3,36,1,1,"y"]],
	"sails":[[41,3,5,4,6.6,Color(.40,.36,.27)],[24,22,5,3,6.6,Color(.47,.42,.32)],[7,5,5,4,6.6,Color(.27,.29,.22)],[22,5,5,3,6.8,Color(.36,.30,.22)],[43,28,6,3,6.6,Color(.27,.29,.22)],[21,45,5,3,6.6,Color(.47,.42,.32)]],
	"sites":[["A",[33,4,7,6]],["B",[7,6,7,7]]],
	"spawns":[[[20,47],[21,47],[23,47],[24,47],[25,47],[21,48],[25,48],[28,48]],[[22,6],[23,6],[24,6],[25,6],[26,6],[22,8],[24,8],[26,8]]],
	"holds":[[[45,4],[39,4],[43,10],[34,11],[30,9],[36,3]],[[5,5],[14,14],[14,5],[18,14],[12,12],[5,15]]],
	"routes":[[[[37,44],[38,41],[41,38],[46,30],[46,20],[45,13]],[[25,41],[28,36],[30,31],[30,22],[34,17]],[[33,40],[38,41],[46,36],[46,22],[45,13]]],[[[14,38],[7,33],[7,28],[8,22],[8,17]],[[25,41],[25,30],[20,27],[12,27],[8,22]],[[25,41],[25,24],[25,16],[22,13],[17,9]]]],
	"mids":[[25,30],[25,16],[30,26],[20,28]],"dm":[[17,46],[32,47],[46,41],[45,14],[46,3],[37,3],[22,9],[5,8],[13,16],[7,27],[4,35],[25,32],[34,20],[40,38],[21,14],[14,40]]},
"port": {"size":[44,38],"wall":["corr","dconc","brick"],"tint":[Color(0.62,0.72,0.8),Color(0.9,0.92,0.95),Color(0.85,0.8,0.78)],"hmin":7.0,"hvar":3.0,
	"floor":"asph","floor2":"slab","ftint":Color(1.35,1.38,1.42),"inner":"slab","itint":Color(2.0,2.0,2.0),
	"sky":[Color(0.32,0.42,0.54),Color(0.78,0.76,0.74)],"sun":[Vector3(-0.72,-2.3,0),Color(1,0.86,0.7),1.15],"amb":[Color(0.68,0.74,0.84),0.72],"fog":[Color(0.7,0.73,0.76),0.0045],
	"fill":[[2,2,40,34,"."],[16,12,12,14,"#"],[17,13,10,12,"r"],[21,25,2,1,"d"],[21,12,2,1,"d"],[16,18,1,2,"d"],[27,18,1,2,"d"],
	[14,2,1,7,"#"],[29,2,1,7,"#"],[14,5,1,2,"d"],[29,5,1,2,"d"],
	[4,14,6,1,"K"],[12,14,2,1,"K"],[2,22,6,1,"K"],[10,22,4,1,"K"],[30,14,6,1,"K"],[38,14,4,1,"K"],[31,22,3,1,"K"],[36,22,6,1,"K"],
	[12,29,8,1,"K"],[24,29,8,1,"K"],[5,25,1,4,"K"],[38,25,1,4,"K"],[9,17,1,3,"c"],[34,17,1,3,"c"],[2,18,1,2,"c"],
	[36,5,4,4,"p"],[35,6,1,2,">"],[38,5,1,1,"P"],[36,9,4,1,"^"],
	[20,16,1,3,"c"],[23,19,1,3,"c"],[18,22,1,1,"o"],[25,14,1,1,"o"],[18,14,1,1,"t"],[25,23,1,1,"t"],[21,18,1,1,"o"],
	[32,4,1,1,"o"],[32,9,1,1,"O"],[33,9,1,1,"o"],[41,11,1,1,"t"],[31,12,2,1,"n"],
	[6,5,1,1,"O"],[7,5,1,1,"o"],[11,9,1,1,"O"],[4,10,3,1,"c"],[9,7,1,1,"o"],[2,2,1,1,"t"],[13,11,1,1,"o"],[12,3,1,1,"t"],
	[17,10,1,1,"o"],[26,10,1,1,"O"],[22,8,2,1,"n"],[16,27,1,1,"o"],[27,27,1,1,"O"],[3,31,1,1,"o"],[40,31,1,1,"O"],[8,32,2,1,"n"],[34,33,1,1,"t"],[21,30,1,1,"o"],[14,34,1,1,"O"],[29,34,1,1,"o"],[14,25,1,1,"o"],[29,24,1,1,"t"],[9,5,1,1,"O"],[5,7,1,1,"o"],[9,9,1,1,"o"],[33,5,1,1,"O"],[37,11,1,1,"O"],[36,12,1,1,"o"],[15,20,1,1,"o"],[28,20,1,1,"o"],[4,17,1,1,"o"],[12,18,1,1,"O"],[31,17,1,1,"O"],[39,18,1,1,"o"],[3,24,1,1,"O"],[34,25,1,1,"O"],[9,26,1,1,"o"],[23,27,1,1,"O"],[18,31,1,1,"O"],[26,31,1,1,"o"],[18,7,1,1,"O"],[25,6,1,1,"o"],[24,23,1,1,"o"],[19,23,1,1,"O"]],
	"sites":[["A",[33,4,7,5]],["B",[4,4,7,5]]],
	"spawns":[[[18,33],[20,33],[22,33],[24,33],[26,33],[19,34],[23,34],[25,34]],[[18,4],[20,4],[22,4],[24,4],[26,4],[19,5],[21,5],[25,5]]],
	"holds":[[[40,4],[31,3],[34,11],[31,10],[39,12],[37,13]],[[3,4],[12,5],[10,12],[3,12],[12,10],[7,3]]],
	"routes":[[[[36,31],[41,27],[35,22],[36,16],[37,14]],[[22,28],[22,23],[25,18],[29,18],[29,14]],[[30,26],[30,18],[37,14]]],[[[8,30],[3,27],[8,22],[7,18],[3,14]],[[22,28],[22,23],[18,18],[14,18],[11,14]],[[14,27],[15,18],[11,14]]]],
	"mids":[[22,14],[15,16],[29,16],[22,23]],"dm":[[3,34],[40,34],[3,25],[40,25],[22,23],[18,15],[36,18],[7,18],[31,3],[3,3],[40,12],[22,10]]},
"train": {"size":[36,28],"wall":["dconc","dconc","dconc"],"tint":[Color(1.15,1.18,1.22),Color(1.05,1.08,1.12),Color(1.15,1.18,1.22)],"hmin":6.5,"hvar":0.0,
	"floor":"asph","floor2":"slab","ftint":Color(1.0,1.02,1.06),"inner":"slab","itint":Color(2,2,2),
	"sky":[Color(0.34,0.42,0.52),Color(0.70,0.73,0.76)],"sun":[Vector3(-0.85,0.55,0),Color(1,0.96,0.86),1.15],"amb":[Color(0.74,0.8,0.92),0.72],"fog":[Color(0.8,0.88,0.95),0.002],
	"fill":[[1,3,34,24,"."],[4,14,5,1,"w"],[14,14,5,1,"w"],[25,14,6,1,"w"],[8,20,4,1,"w"],[20,20,4,1,"w"],[30,20,3,1,"w"],[2,17,1,1,"y"],[33,17,1,1,"y"],[1,24,1,1,"y"],[34,24,1,1,"y"],[12,17,1,1,"o"],[22,17,1,1,"O"],[17,23,1,1,"o"],[27,23,1,1,"O"],[6,24,1,1,"o"]],
	"sites":[],"spawns":[[[10,24],[14,18],[18,22],[24,24],[28,18],[31,23],[8,18],[20,25]],[[17,9],[18,9],[16,9],[19,9],[15,9],[20,9],[14,9],[21,9]]],
	"holds":[[],[]],"routes":[[],[]],"mids":[[17,3],[17,12],[10,16],[25,16]],"dm":[[10,24],[14,18],[18,22],[24,24],[28,18],[31,23],[3,20],[32,8]]},
"hangar": {"size":[26,20],"wall":["corr","dconc","corr"],"tint":[Color(0.75,0.8,0.86),Color(0.95,0.95,0.95),Color(0.85,0.62,0.45)],"hmin":7.5,"hvar":0.0,
	"floor":"slab","floor2":"plate","ftint":Color(2.1,2.1,2.05),"inner":"slab","itint":Color(2,2,2),
	"sky":[Color(0.2,0.3,0.5),Color(0.9,0.72,0.58)],"sun":[Vector3(-0.8,0.5,0),Color(1,0.85,0.68),1.3],"amb":[Color(0.74,0.74,0.85),0.68],"fog":[Color(0.85,0.75,0.68),0.004],
	"fill":[[1,1,24,18,"."],[10,8,6,4,"p"],[9,9,1,2,">"],[16,9,1,2,"<"],[12,8,2,1,"P"],[12,11,2,1,"P"],
	[5,4,1,4,"K"],[5,12,1,4,"K"],[20,4,1,4,"K"],[20,12,1,4,"K"],[11,4,4,1,"c"],[11,15,4,1,"c"],[8,3,1,1,"O"],[17,16,1,1,"O"],[8,16,1,1,"o"],[17,3,1,1,"o"],
	[3,9,1,2,"w"],[22,9,1,2,"w"],[8,7,1,1,"t"],[17,12,1,1,"t"],[2,2,1,1,"t"],[23,17,1,1,"t"],[13,1,2,1,"n"],[3,7,1,1,"o"],[3,14,1,1,"O"],[22,12,1,1,"o"],[22,5,1,1,"O"],[7,13,1,1,"o"],[18,6,1,1,"o"],[11,18,2,1,"n"]],
	"sites":[],"spawns":[[[2,16],[2,14],[2,12],[3,17],[4,17],[2,10],[3,13],[2,17]],[[23,3],[23,5],[23,7],[22,2],[21,2],[23,9],[22,6],[23,2]]],
	"holds":[[],[]],"routes":[[],[]],"mids":[[7,10],[18,10],[13,2],[13,17],[13,6],[13,13]],"dm":[[3,3],[23,2],[2,17],[23,16],[13,2],[12,17],[7,10],[18,10],[13,6],[13,13]]}}

const SOLID := "#oOwcKPstynb"
const ROOF := ["r", "d", "a"]
const SOFT := "oOPst"      # простреливаемое
const PAINT := [Color(.34,.13,.10),Color(.13,.20,.27),Color(.19,.25,.19),Color(.42,.31,.15),Color(.32,.33,.33),Color(.15,.17,.20)]
const CLOTH := [Color(.36,.18,.13),Color(.22,.27,.27),Color(.44,.38,.27),Color(.26,.28,.20),Color(.50,.46,.38)]

var id := "bazar"
var d: Dictionary
var W := 0
var H := 0
var g: Array[PackedByteArray] = []
var body: StaticBody3D
var sites := []        # {name, rect: Rect2 (м), pos}
var bufs := {}
var rng := RandomNumberGenerator.new()
var sun: DirectionalLight3D
var env: Environment

func desert() -> bool: return id in ["bazar", "dune"]
func ch(x: int, z: int) -> String:
	if x < 0 or z < 0 or x >= W or z >= H: return "#"
	return char(g[z][x])

func load_grid(map_id: String) -> void:
	id = map_id; d = DATA[id]; W = d.size[0]; H = d.size[1]
	g.clear()
	for z in H:
		var r := PackedByteArray(); r.resize(W); r.fill("#".unicode_at(0)); g.append(r)
	for f in d.fill:
		for z in range(f[1], f[1] + f[3]):
			for x in range(f[0], f[0] + f[2]): g[z][x] = (f[4] as String).unicode_at(0)
	sites.clear()
	for s in d.sites:
		var r := Rect2(s[1][0] * C, s[1][1] * C, s[1][2] * C, s[1][3] * C)
		sites.append({"name": s[0], "rect": r, "pos": Vector3(r.get_center().x, 0, r.get_center().y)})

## Клетка под крышей: сам проход или предмет, стоящий внутри помещения
func rc(x: int, z: int) -> String:
	var c := ch(x, z)
	if c in SOLID and c != "#":
		for o in DIRS:
			if ch(x + o[0], z + o[1]) == "r": return "r"
	return c

func bh(x: int, z: int) -> float:
	var k := absi(hash(Vector2i(x / 7, z / 6)) ) % 1000 / 1000.0
	return d.hmin + snappedf(k * d.hvar, 0.5)

func style(x: int, z: int) -> int:
	return absi(hash(Vector2i(x / 7 + 31, z / 6 + 7))) % 3

func top(x: int, z: int) -> float:
	match ch(x, z):
		"#": return bh(x, z)
		"o", "w": return 1.25
		"b": return 1.2
		"t", "s": return 1.0
		"y": return 0.7
		"O": return 2.25
		"n": return 1.45
		"c": return 2.6
		"K": return 5.2
		"p": return RAMP_H
		"P": return RAMP_H + 1.25
	return 0.0

func pos_of(c: Array) -> Vector3:
	return Vector3((c[0] + 0.5) * C, RAMP_H if ch(c[0], c[1]) == "p" else 0.0, (c[1] + 0.5) * C)

func cell_at(p: Vector3) -> String: return ch(int(floor(p.x / C)), int(floor(p.z / C)))
func in_site(p: Vector3) -> int:
	for i in sites.size():
		if sites[i].rect.has_point(Vector2(p.x, p.z)): return i
	return -1

# ---------- запуск в игре ----------
var lm_tex: Texture2DArray
var lm_rid: RID
var lm_inst: RID
func _exit_tree() -> void:
	if lm_inst.is_valid(): RenderingServer.free_rid(lm_inst); RenderingServer.free_rid(lm_rid); lm_inst = RID(); lm_rid = RID()
func setup(map_id: String) -> void:
	load_grid(map_id)
	make_collision()
	var mp := "res://nav/%s_mesh.res" % id
	var mesh: ArrayMesh
	if ResourceLoader.exists(mp): mesh = load(mp)
	else: mesh = build_mesh(false)
	for i in mesh.get_surface_count(): mesh.surface_set_material(i, material(mesh.surface_get_name(i)))
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(mi)
	var lp := "res://nav/%s_lm.res" % id
	if ResourceLoader.exists(lp):      # просчитанный свет: небо, отражения, лампы
		lm_tex = Texture2DArray.new(); lm_tex.create_from_images([load(lp) as Image]); lm_rid = RenderingServer.lightmap_create(); RenderingServer.lightmap_set_textures(lm_rid, lm_tex.get_rid(), false); lm_inst = RenderingServer.instance_create2(lm_rid, get_world_3d().scenario)
		RenderingServer.instance_geometry_set_lightmap(mi.get_instance(), lm_inst, Rect2(0, 0, 1, 1), 0)
	var np := "res://nav/%s_nav.res" % id
	var reg := NavigationRegion3D.new()
	reg.navigation_mesh = load(np) if ResourceLoader.exists(np) else make_nav()
	add_child(reg)
	_props(); make_env()
	for s in sites:
		var l := Label3D.new(); l.text = s.name; l.font_size = 512; l.pixel_size = 0.006; l.modulate = Color(1, 0.75, 0.3, 0.55)
		l.outline_size = 0; l.rotation.x = -PI / 2; l.shaded = false; l.no_depth_test = false
		var free_c: Vector3 = s.pos
		l.position = free_c + Vector3(0, 0.03 + (RAMP_H if cell_at(free_c) == "p" else 0.0), 0); add_child(l)

## Модели предметов: одинаковые рисуются одним вызовом (MultiMesh)
## Предметы, которых много: облегчённый меш (треугольников), см. tools/low.gd
const LOW := {"crate":1500,"blue":1200}
const PROP := {"crate":"wc/wooden_crate_01.gltf","blue":"barrel-blue.glb","car":"covered-car.glb","tyre":"tyre.glb","bag":""}
## Мелочь вдоль стен: [модель, высота, вынос от стены]. Стоит вплотную и не мешает ходить
const NEAR := {"bazar":[["potted_plant_02",.8],["planter_stone",.72],["planter_box_01",.42],["trashbag",.55],["metal_trash_can",.88],["cardboard_box_01",.36],["plastic_crate_02",.27],["wooden_barrels_01",.8],["wine_barrel_01",.78],["painted_wooden_bench",.85],["propane_tank",.55],["plastic_monobloc_chair_01",.85],["standing_chalkboard_01",1.0],["utility_box_01",1.1],["wooden_crate_02",.45]],
	"port":[["trashbag",.55],["metal_trash_can",.88],["metal_jerrycan",.45],["metal_tool_chest",.65],["portable_generator",.58],["utility_box_01",1.12],["utility_box_02",1.12],["hand_truck",1.35],["old_military_crate",.3],["barrel_stove",.86],["propane_tank",.55],["fire_hydrant",.8],["cardboard_box_01",.38],["plastic_crate_01",.28]]}
const INSIDE := [["steel_frame_shelves_01",2.1],["cardboard_box_01",.4],["plastic_crate_02",.27],["old_military_crate",.32],["metal_tool_chest",.65],["wooden_barrels_01",.85],["plastic_monobloc_chair_01",.85],["trashbag",.5]]
const STACK := ["cardboard_box_01","plastic_crate_01","plastic_crate_02","old_military_crate","wooden_crate_02"]
const AWN := ["awning_24_red","awning_24_blue","awning_24_ochre"]
var plog := []      # [сетка, положения, это мелочь] для просчёта света
var pcol: PackedColorArray
var mats2 := {}
func _props() -> void:
	plog.clear(); var pi_ := 0; var pp := "res://nav/%s_pc.res" % id; pcol = load(pp).get_meta("c") if ResourceLoader.exists(pp) else PackedColorArray()
	var put := {}; rng.seed = hash(id + "p")
	var add := func(n: String, p: Vector3, size: Vector3, ry: float) -> void:      # size: нужные габариты, 0 — сохранить пропорции
		if not put.has(n): put[n] = []
		put[n].append([p, size, ry])
	for z in H:
		for x in W:
			var m := Vector3(x * C + 1, 0, z * C + 1); var j := rng.randf_range(-.05, .05)
			match ch(x, z):
				"o", "P":
					if ch(x, z) == "P": m.y = RAMP_H
					var q := rng.randf(); add.call("crate" if q < .5 else ("pallet_boxes" if q < .78 else "pallet_sacks"), m, Vector3(1.86, 1.25, 1.86), j + PI / 2 * (rng.randi() % 4))
				"O": add.call("crate", m, Vector3(1.9, 1.25, 1.9), j); add.call("crate" if rng.randf() < .55 else "pallet_boxes", m + Vector3(0, 1.25, 0), Vector3(1.7, 1.0, 1.7), -j * 2 + PI / 2)
				"t":
					var q := 0
					for o in [Vector3(-.38,0,-.36), Vector3(.38,0,-.32), Vector3(.02,0,.4)]: add.call(["blue","barrel_stove","blue"][rng.randi() % 3] if not desert() else ["blue","wooden_barrels_01","wine_barrel_01","barrel_stove"][rng.randi() % 4], m + o, Vector3(0, .95, 0), rng.randf() * TAU); q += 1
					add.call("tyre", m + Vector3(.85, 0, .75), Vector3(0, .2, 0), j)
				"b":
					var hz := ch(x - 1, z) == "b" or ch(x + 1, z) == "b" or ch(x, z - 1) != "b" and ch(x, z + 1) != "b"; var ry := 0.0 if hz else PI / 2
					for lv in 4:
						for i in (2 if lv % 2 == 0 else 3):
							for w in (2 if lv < 2 else 1):
								var o := Vector3((i - .5) * 1.0 if lv % 2 == 0 else (i - 1) * .72, lv * .295, (w - .5) * .42 if lv < 2 else 0.0); add.call("bag", m + Basis(Vector3.UP, ry) * o, Vector3(1.03 if lv % 2 == 0 else .77, .34, .48), ry + rng.randf_range(-.07, .07))
				"n":
					if ch(x + 1, z) == "n" and ch(x - 1, z) != "n":
						if desert() and (x + z) % 3 == 0: add.call("hand_cart_sacks", m + Vector3(1, 0, 0), Vector3(1.7, 1.3, 3.7), PI / 2)
						else: add.call("car", m + Vector3(1, 0, 0), Vector3(0, 1.45, 0), PI / 2)
				"s": add.call("market_stall_red" if (x + z) % 2 else "market_stall_blue", m, Vector3(2.35, 2.35, 1.9), PI / 2 * (rng.randi() % 4))
	_decor(add)
	for n in put:
		var sc: Node3D = _bag_node() if n == "bag" else load("res://assets/real/" + PROP[n] if PROP.has(n) else "res://assets/deco/%s.glb" % n).instantiate(); add_child(sc); var bb := AABB(); var first := true; var mis := sc.find_children("*", "MeshInstance3D", true, false)
		for q in mis: var b: AABB = q.global_transform * q.get_aabb(); bb = b if first else bb.merge(b); first = false
		if n == "car" and bb.size.x > bb.size.z:
			for e in put[n]: e[2] = 0.0
		for q in mis:
			var msh: Mesh = q.mesh; var lp := "res://assets/low/%s_%d.res" % [n, mis.find(q)]
			if LOW.has(n) and ResourceLoader.exists(lp): msh = load(lp); msh.surface_set_material(0, q.mesh.surface_get_material(0))
			# куски по 24 м, чтобы невидимое отсекалось
			var cells := {}
			for e in put[n]:
				var ck := Vector2i(e[0].x / 24, e[0].z / 24)
				if not cells.has(ck): cells[ck] = []
				var k: Vector3 = e[1] / bb.size if e[1].x > 0 else Vector3.ONE * e[1].y / bb.size.y
				cells[ck].append(Transform3D(Basis(Vector3.UP, e[2]) * Basis.from_scale(k), e[0]) * Transform3D(Basis.IDENTITY, -Vector3(bb.get_center().x, bb.position.y, bb.get_center().z)) * q.global_transform)
			for ck in cells:
				var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = msh; mm.use_colors = pcol.size() > 0; mm.instance_count = cells[ck].size(); plog.append([msh, cells[ck], bb.size.y])
				for i in cells[ck].size():
					mm.set_instance_transform(i, cells[ck][i])
					if pcol.size(): mm.set_instance_color(i, pcol[pi_] if pi_ < pcol.size() else Color.WHITE); pi_ += 1
				var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.lod_bias = .7; add_child(mi); if pcol.size(): _tintable(msh)
				if not PROP.has(n) and bb.size.y < 1.0: mi.visibility_range_end = 46; mi.cast_shadow = 1 if bb.size.y > .5 else 0
		remove_child(sc); sc.queue_free()

func _bag_node() -> Node3D:
	var o := Node3D.new(); var i := MeshInstance3D.new(); i.mesh = load("res://assets/low/bag.res"); o.add_child(i); return o
## Материал предмета принимает цвет экземпляра (освещённость места)
func _tintable(m: Mesh) -> void:
	for i in m.get_surface_count():
		var t := m.surface_get_material(i) as StandardMaterial3D
		if t and not t.vertex_color_use_as_albedo and not (m.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR): t.vertex_color_use_as_albedo = true

## Улица обжита: навесы, балконы, фонари и кондиционеры на стенах, под ними утварь, ящики, цветы
func _decor(add: Callable) -> void:
	var bz := desert(); var near: Array = NEAR.bazar if desert() else NEAR.port
	for z in H:
		for x in W:
			if ch(x, z) != "#": continue
			var hh := bh(x, z)
			for k in 4:
				var nx: int = x + DIRS[k][0]; var nz: int = z + DIRS[k][1]; var o := ch(nx, nz)
				if not o in [".", ",", "r"] or id == "train" and k >= 0 and edge(x, z, k)[2].z > .5 and z < 5: continue
				var e := edge(x, z, k); var n: Vector3 = e[2]; var c: Vector3 = (e[0] + e[1]) / 2; var al: Vector3 = (e[1] - e[0]).normalized(); var ry := atan2(n.x, n.z); var i := x if n.x == 0 else z; var r := rng.randf()
				if o == "r":
					if r < .30: var q: Array = INSIDE[rng.randi() % INSIDE.size()]; add.call(q[0], c + n * .32 + al * rng.randf_range(-.4, .4), Vector3(0, q[1], 0), ry)
					continue
				# на стене
				var w := rng.randf()
				if bz:
					if i % 2 == 1 and w < .10: add.call(AWN[2], c + n * .62 + Vector3(0, 2.62, 0), Vector3(2.0, .85, 1.25), ry)
					elif i % 2 == 0 and w < .30 and hh > 5.8: add.call("balcony_iron", c + n * .32 + Vector3(0, 3.18, 0), Vector3(1.75, 1.3, .62), ry)
					elif w < .44: add.call("street_lamp_02", c + n * .42 + Vector3(0, 2.7, 0), Vector3(0, 1.35, 0), ry)
					elif w < .54: add.call("exterior_aircon_unit", c + n * .24 + al * .3 + Vector3(0, 3.0, 0), Vector3(0, .85, 0), ry)
					elif w < .58: add.call("security_camera_01", c + n * .3 + Vector3(0, 3.1, 0), Vector3(0, .3, 0), ry)
				else:
					if w < .16: add.call("industrial_wall_lamp", c + n * .08 + Vector3(0, 2.7, 0), Vector3(0, .45, 0), ry)
					elif w < .30: add.call("exterior_aircon_unit", c + n * .24 + Vector3(0, 3.0, 0), Vector3(0, .95, 0), ry)
					elif w < .38: add.call("power_box_01", c + n * .22 + Vector3(0, 1.25, 0), Vector3(0, .6, 0), ry)
					elif w < .43 and id == "port": add.call("lifebuoy", c + n * .1 + Vector3(0, 1.4, 0), Vector3(0, .8, 0), ry)
					elif w < .50: add.call("security_camera_01", c + n * .3 + Vector3(0, 3.1, 0), Vector3(0, .3, 0), ry)
				# у стены
				if r > .62: continue
				var a: Array = near[rng.randi() % near.size()]; var p: Vector3 = c + n * .36 + al * rng.randf_range(-.45, .45); var sk := rng.randf_range(-.12, .12); add.call(a[0], p, Vector3(0, a[1], 0), ry + sk)
				if a[0] in STACK:
					for q in 1 + rng.randi() % 2: add.call(a[0], p + Vector3(0, a[1] * (q + 1) * .97, 0), Vector3(0, a[1], 0), ry + rng.randf_range(-.3, .3))
					if r < .25: add.call(a[0], p + al * .62, Vector3(0, a[1], 0), ry + rng.randf_range(-.4, .4))
				elif a[0] == "planter_box_01":
					for q in 3: add.call("shrub_01", p + al * (q - 1) * .26 + Vector3(0, .3, 0), Vector3(0, rng.randf_range(.45, .7), 0), rng.randf() * TAU)
				elif a[0] == "trashbag" and r < .3: add.call("trashbag", p + al * .5, Vector3(0, .42, 0), rng.randf() * TAU)

func material(n: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.albedo_color = Color(VC, VC, VC).linear_to_srgb()      # цвет вершин хранится 8-битным, поэтому поделен на VC
	m.roughness = 0.95; m.metallic_specular = 0.25
	var t: Array = TEX[n]
	if t[0] != "":
		m.albedo_texture = load(T + t[0] + "_d.jpg")
		m.normal_enabled = true; m.normal_texture = load(T + t[0] + "_n.jpg"); m.normal_scale = 1.35
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if n in ["win", "door"]: m.roughness = 1.0; m.roughness_texture = load(T + t[0] + "_r.jpg"); m.metallic_specular = .75 if n == "win" else .4; m.texture_repeat = false
	if n in ["corr", "shut", "plate"]: m.roughness = 0.6; m.metallic_specular = 0.5
	if n == "glass": m.roughness = 0.12; m.metallic_specular = 0.9; m.metallic = 0.3
	if n == "glow": m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if n == "frond": m.albedo_texture = load(T + "frond_d.png"); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = .45; m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.texture_repeat = false; m.backlight_enabled = true; m.backlight = Color(.25, .30, .10)
	if n in ["flat", "canvas"]: m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

## Тени и свечение по выбранному качеству
func light_quality() -> void:
	var q: int = Game.cfg.shq; sun.shadow_enabled = q > 0
	sun.directional_shadow_mode = [0, DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][q]
	sun.directional_shadow_max_distance = [30.0, 34.0, 60.0, 95.0][q]; sun.directional_shadow_split_1 = .22 if q < 3 else .08; sun.directional_shadow_split_2 = .22; sun.directional_shadow_split_3 = .5
	if env: env.glow_enabled = Game.cfg.gfx > 0; env.glow_intensity = .55; env.glow_strength = .9; env.glow_bloom = .04; env.glow_hdr_threshold = .95; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
func make_env() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation = d.sun[0]; sun.light_color = d.sun[1]; sun.light_energy = d.sun[2]
	sun.shadow_blur = 1.6; sun.shadow_bias = 0.05; sun.shadow_normal_bias = 1.4; sun.directional_shadow_blend_splits = true; light_quality()
	add_child(sun)
	env = Environment.new()
	var sk := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://assets/sky/%s.jpg" % ("desert" if desert() else ("dusk" if id == "hangar" else "port"))); pm.filter = true
	sk.sky_material = pm; sk.radiance_size = Sky.RADIANCE_SIZE_128; sk.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY; env.sky = sk
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = d.amb[0]; env.ambient_light_energy = d.amb[1]
	env.fog_enabled = true; env.fog_light_color = d.fog[0]; env.fog_density = d.fog[1]; env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 1.6
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	light_quality(); var we := WorldEnvironment.new(); we.environment = env; add_child(we)

# ---------- столкновения ----------
func _cbox(c: Vector3, s: Vector3) -> void:
	var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = s; cs.shape = b; cs.position = c; body.add_child(cs)

func make_collision() -> void:
	body = StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0; add_child(body)
	_cbox(Vector3(W * C / 2, -0.5, H * C / 2), Vector3(W * C, 1, H * C))
	# жадное объединение одинаковых клеток
	var used := {}
	for z in H:
		for x in W:
			if ch(x, z) != "r" and rc(x, z) == "r": _cbox(Vector3((x + .5) * C, 7.7, (z + .5) * C), Vector3(C, 8.6, C))
			if used.has(Vector2i(x, z)): continue
			var c := ch(x, z)
			if c in [".", ","]: continue
			if c in ["^", "v", "<", ">"]:
				_ramp_shape(x, z, c); continue
			if c == "t":
				_cbox(Vector3((x + .5) * C, 0.5, (z + .5) * C), Vector3(1.5, 1, 1.5)); continue
			if c == "y":
				_cbox(Vector3((x + .5) * C, 0.35, (z + .5) * C), Vector3(1.5, 0.7, 1.5)); _cbox(Vector3((x + .5) * C, 2, (z + .5) * C), Vector3(0.35, 4, 0.35)); continue
			if c == "n":
				if ch(x + 1, z) == "n": used[Vector2i(x + 1, z)] = 1
				_cbox(Vector3((x + 1) * C, 0.5, (z + .5) * C), Vector3(3.9, 1.0, 1.7)); _cbox(Vector3((x + 1) * C - .2, 1.2, (z + .5) * C), Vector3(2.0, 0.5, 1.5)); continue
			var k := "#" if c == "#" else c
			var x2 := x
			while x2 + 1 < W and ch(x2 + 1, z) == k and not used.has(Vector2i(x2 + 1, z)): x2 += 1
			var z2 := z
			while z2 + 1 < H:
				var ok := true
				for q in range(x, x2 + 1):
					if ch(q, z2 + 1) != k or used.has(Vector2i(q, z2 + 1)): ok = false; break
				if not ok: break
				z2 += 1
			for zz in range(z, z2 + 1):
				for xx in range(x, x2 + 1): used[Vector2i(xx, zz)] = 1
			var y0 := 0.0; var y1 := top(x, z)
			if c == "#": y1 = 12.0
			if c == "r": y0 = 3.4; y1 = 12.0
			if c == "d": y0 = 2.7; y1 = 12.0
			if c == "a": y0 = 4.6; y1 = 12.0
			if c == "w":
				_cbox(Vector3((x + x2 + 1) * C / 2, .625, (z + z2 + 1) * C / 2), Vector3((x2 - x + 1) * C, 1.25, (z2 - z + 1) * C)); continue
			_cbox(Vector3((x + x2 + 1) * C / 2, (y0 + y1) / 2, (z + z2 + 1) * C / 2), Vector3((x2 - x + 1) * C, y1 - y0, (z2 - z + 1) * C))

func _ramp_pts(x: int, z: int, c: String) -> Array:
	var x0 := x * C; var x1 := x0 + C; var z0 := z * C; var z1 := z0 + C
	var a := [0.0, 0.0, 0.0, 0.0]   # NW NE SE SW
	match c:
		"^": a = [RAMP_H, RAMP_H, 0.0, 0.0]
		"v": a = [0.0, 0.0, RAMP_H, RAMP_H]
		">": a = [0.0, RAMP_H, RAMP_H, 0.0]
		"<": a = [RAMP_H, 0.0, 0.0, RAMP_H]
	return [Vector3(x0, a[0], z0), Vector3(x1, a[1], z0), Vector3(x1, a[2], z1), Vector3(x0, a[3], z1)]

func _ramp_shape(x: int, z: int, c: String) -> void:
	var p := _ramp_pts(x, z, c); var pts := PackedVector3Array()
	for v in p: pts.append(v); pts.append(Vector3(v.x, -0.3, v.z))
	var cs := CollisionShape3D.new(); var s := ConvexPolygonShape3D.new(); s.points = pts; cs.shape = s; body.add_child(cs)

func make_nav() -> NavigationMesh:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.25; nm.cell_height = 0.25; nm.agent_radius = 0.5; nm.agent_height = 1.75; nm.agent_max_climb = 0.25; nm.agent_max_slope = 45.0
	nm.region_min_size = 12.0; nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS; nm.geometry_collision_mask = 1
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, self)
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	return nm

# ---------- геометрия ----------
func _b(m: String) -> Dictionary:
	if not bufs.has(m): bufs[m] = {"v":PackedVector3Array(),"n":PackedVector3Array(),"u":PackedVector2Array(),"c":PackedColorArray()}
	return bufs[m]

## Четырёхугольник a-b-c-d (по часовой, если смотреть снаружи), разбитый на nu×nv
## Развёртки для карты света: [материал, первая вершина, a, b, c, e, нормаль, nu, nv, x, y, w, h]
var charts := []
var lm_size := Vector2i(2048, 2048)
const LD := 8.0      # точек карты света на метр
func _pack() -> void:
	for q in charts:
		var lu: float = maxf(q[2].distance_to(q[3]), q[5].distance_to(q[4])); var lv: float = maxf(q[2].distance_to(q[5]), q[3].distance_to(q[4])); var k := LD if minf(lu, lv) > .5 else 2.5
		q[11] = clampi(ceili(lu * k), 1, 200) + 1; q[12] = clampi(ceili(lv * k), 1, 200) + 1
	var o := range(charts.size()); o.sort_custom(func(a, b): return charts[a][12] > charts[b][12] if charts[a][12] != charts[b][12] else a < b)
	var x := 0; var y := 0; var rh := 0
	for i in o:
		var q: Array = charts[i]
		if x + q[11] + 2 > lm_size.x: x = 0; y += rh; rh = 0
		q[9] = x + 1; q[10] = y + 1; x += q[11] + 2; rh = maxi(rh, q[12] + 2)
	lm_size.y = 1024
	while lm_size.y < y + rh: lm_size.y += 512

func quad(m: String, a: Vector3, b: Vector3, c: Vector3, e: Vector3, col: Color, nu := 1, nv := 1) -> void:
	var B := _b(m); var n := (c - a).cross(b - a).normalized(); var s: float = TEX[m][1]
	var lc := col.srgb_to_linear() if col.r <= 1.0 else col
	var uvf := func(p: Vector3) -> Vector2:
		if absf(n.y) > 0.6: return Vector2(p.x, p.z) / s
		if absf(n.x) > absf(n.z): return Vector2(p.z * signf(-n.x), -p.y) / s
		return Vector2(p.x * signf(n.z), -p.y) / s
	if m != "glow": charts.append([m, B.v.size(), a, b, c, e, n, nu, nv, 0, 0, 0, 0])
	for i in nu:
		for j in nv:
			var u0 := float(i) / nu; var u1 := float(i + 1) / nu; var v0 := float(j) / nv; var v1 := float(j + 1) / nv
			var P := func(u: float, v: float) -> Vector3: return a.lerp(b, u).lerp(e.lerp(c, u), v)
			var q := [P.call(u0, v0), P.call(u1, v0), P.call(u1, v1), P.call(u0, v1)]
			for k in [0, 1, 2, 0, 2, 3]:
				B.v.append(q[k]); B.n.append(n); B.u.append(uvf.call(q[k])); B.c.append(lc)

func box(m: String, c: Vector3, s: Vector3, col: Color, bs := Basis.IDENTITY, bottom := false) -> void:
	var h := s / 2
	var p := func(x: float, y: float, z: float) -> Vector3: return c + bs * Vector3(x * h.x, y * h.y, z * h.z)
	quad(m, p.call(-1,1,1), p.call(1,1,1), p.call(1,-1,1), p.call(-1,-1,1), col)
	quad(m, p.call(1,1,-1), p.call(-1,1,-1), p.call(-1,-1,-1), p.call(1,-1,-1), col)
	quad(m, p.call(1,1,1), p.call(1,1,-1), p.call(1,-1,-1), p.call(1,-1,1), col)
	quad(m, p.call(-1,1,-1), p.call(-1,1,1), p.call(-1,-1,1), p.call(-1,-1,-1), col)
	quad(m, p.call(-1,1,-1), p.call(1,1,-1), p.call(1,1,1), p.call(-1,1,1), col)
	if bottom: quad(m, p.call(-1,-1,1), p.call(1,-1,1), p.call(1,-1,-1), p.call(-1,-1,-1), col)

func cyl(m: String, base: Vector3, r0: float, r1: float, hh: float, col: Color, n := 10, cap := true) -> void:
	for i in n:
		var a := TAU * i / n; var b := TAU * (i + 1) / n
		var A := Vector3(cos(a), 0, sin(a)); var Bv := Vector3(cos(b), 0, sin(b)); var up := Vector3(0, hh, 0)
		quad(m, base + Bv * r1 + up, base + A * r1 + up, base + A * r0, base + Bv * r0, col)
		if cap: quad(m, base + up, base + A * r1 + up, base + Bv * r1 + up, base + up, col)

func build_mesh(ao: bool) -> ArrayMesh:
	bufs.clear(); charts.clear(); rng.seed = hash(id)
	var ft: Color = d.ftint
	for z in H:
		for x in W:
			var c := ch(x, z); var p := Vector3(x * C, 0, z * C); var mid := p + Vector3(1, 0, 1)
			if c != "#": _floor(x, z, c, p, ft)
			if c != "r" and rc(x, z) == "r": _roofed(x, z, "r")
			match c:
				"#": _building(x, z)
				"r", "d", "a": _roofed(x, z, c)
				"w": _wall_low(mid)
				"s": pass
				"y": _palm(mid)
				"c", "K": _container(x, z, c)
				"p", "P": _platform(x, z)
				"^", "v", "<", ">": _ramp(x, z, c)
	_sites(); _skyline(); _wires(); _sails()
	_pack()
	for m in bufs: bufs[m].l = PackedVector2Array(); bufs[m].l.resize(bufs[m].v.size())
	for q in charts:
		var i0: int = q[1]; var L: PackedVector2Array = bufs[q[0]].l
		for i in q[7]:
			for j in q[8]:
				for k in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]: L[i0] = Vector2(q[9] + .5 + (i + k[0]) / float(q[7]) * (q[11] - 1), q[10] + .5 + (j + k[1]) / float(q[8]) * (q[12] - 1)) / Vector2(lm_size); i0 += 1
		bufs[q[0]].l = L
	var mesh := ArrayMesh.new()
	var ks := bufs.keys(); ks.sort()
	for m in ks:
		var B: Dictionary = bufs[m]
		if ao: _bake_ao(B, m)
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in B.v.size():
			st.set_normal(B.n[i]); st.set_uv(B.u[i]); st.set_uv2(B.l[i]); st.set_color(Color(B.c[i].r / VC, B.c[i].g / VC, B.c[i].b / VC).linear_to_srgb()); st.add_vertex(B.v[i])
		st.index()
		if TEX[m][0] != "": st.generate_tangents()
		st.commit(mesh); mesh.surface_set_name(mesh.get_surface_count() - 1, m)
	return mesh

## Грязь у земли и разводы; сам свет считает tools/lightmap.py
func _bake_ao(B: Dictionary, m: String) -> void:
	if m == "glow" or m == "glass": return
	for i in B.v.size():
		var v: Vector3 = B.v[i]; var n: Vector3 = B.n[i]
		if absf(n.y) > .3: continue
		var f := lerpf(.70, 1.0, smoothstep(-.1, 1.8, v.y)) * (.90 + .10 * sin(v.x * .9 + v.z * 1.3) * sin(v.y * .8 + v.x * .37)); var c: Color = B.c[i]; B.c[i] = Color(c.r * f, c.g * f, c.b * f)

## Данные для просчёта света: развёртки, предметы, лампы
func export_light(path: String) -> void:
	var names := []; var F := PackedFloat32Array()
	for q in charts:
		if not names.has(q[0]): names.append(q[0])
		var col := Color(0, 0, 0); var nn: int = q[7] * q[8] * 6
		for i in nn: col += bufs[q[0]].c[q[1] + i]
		for p in [q[2], q[3], q[4], q[5], q[6]]: F.append_array([p.x, p.y, p.z])
		F.append_array([col.r / nn, col.g / nn, col.b / nn, names.find(q[0]), q[9], q[10], q[11], q[12]])
	var pr := []; var G := PackedFloat32Array()
	for p in plog:
		var fc: PackedVector3Array = p[0].get_faces(); pr.append([G.size(), fc.size(), p[1].size(), p[2]])
		for v in fc: G.append_array([v.x, v.y, v.z])
		for t: Transform3D in p[1]: G.append_array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z])
	var lamps := []
	for z in H:
		for x in W:
			if x % 3 == 1 and z % 3 == 1 and ch(x, z) == "r": lamps.append([x * C + 1, 3.0, z * C + 1])
	var sd := -(Basis.from_euler(d.sun[0]).z); var sc: Color = d.sun[1].srgb_to_linear(); var am: Color = d.amb[0].srgb_to_linear()
	var h := {"names":names, "tex":names.map(func(k): return TEX[k][0]), "charts":charts.size(), "props":pr, "lamps":lamps, "size":[lm_size.x, lm_size.y], "sun":[sd.x, sd.y, sd.z], "sunc":[sc.r * d.sun[2], sc.g * d.sun[2], sc.b * d.sun[2]], "amb":[am.r * d.amb[1], am.g * d.amb[1], am.b * d.amb[1]], "nf":F.size()}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/lm")); var f := FileAccess.open(path + ".json", FileAccess.WRITE); f.store_string(JSON.stringify(h)); f = FileAccess.open(path + ".bin", FileAccess.WRITE); f.store_buffer(F.to_byte_array()); f.store_buffer(G.to_byte_array())

func _floor(x: int, z: int, c: String, p: Vector3, ft: Color) -> void:
	if c in ["p", "P", "^", "v", "<", ">"]: return
	var m: String = d.floor; var t := ft
	if c == ",": m = d.floor2; t = d.get("f2tint", ft)
	elif c in ROOF: m = d.inner; t = d.itint
	elif c in SOLID:
		for o in [[1,0],[-1,0],[0,1],[0,-1]]:
			if ch(x + o[0], z + o[1]) == ",": m = d.floor2; t = d.get("f2tint", ft)
			if ch(x + o[0], z + o[1]) == "r": m = d.inner; t = d.itint
	quad(m, p, p + Vector3(C, 0, 0), p + Vector3(C, 0, C), p + Vector3(0, 0, C), t, 2, 2)

const DIRS := [[0,1],[1,0],[0,-1],[-1,0]]
## Точки грани клетки (x,z) в сторону k: левый и правый край, если смотреть снаружи
func edge(x: int, z: int, k: int) -> Array:
	var x0 := x * C; var x1 := x0 + C; var z0 := z * C; var z1 := z0 + C
	match k:
		0: return [Vector3(x0,0,z1), Vector3(x1,0,z1), Vector3(0,0,1)]
		1: return [Vector3(x1,0,z1), Vector3(x1,0,z0), Vector3(1,0,0)]
		2: return [Vector3(x1,0,z0), Vector3(x0,0,z0), Vector3(0,0,-1)]
	return [Vector3(x0,0,z0), Vector3(x0,0,z1), Vector3(-1,0,0)]

func face(m: String, e: Array, y0: float, y1: float, col: Color, nu := 2) -> void:
	if y1 - y0 < 0.02: return
	var U0 := Vector3(0, y0, 0); var U1 := Vector3(0, y1, 0)
	quad(m, e[0] + U1, e[1] + U1, e[1] + U0, e[0] + U0, col, nu, maxi(1, int(round((y1 - y0) / 1.1))))

func _strip(e: Array, y: float, hh: float, dep: float, col: Color, m := "trim") -> void:
	if m == "trim": col = Color(col.r * 1.5, col.g * 1.5, col.b * 1.5)
	var n: Vector3 = e[2]; var o: Vector3 = (e[0] + e[1]) / 2 + n * dep / 2 + Vector3(0, y, 0)
	box(m, o, Vector3(C if n.x == 0 else dep, hh, dep if n.x == 0 else C), col, Basis.IDENTITY, true)

func _open(c: String) -> bool: return c != "#"

func _building(x: int, z: int) -> void:
	var hh := bh(x, z); var st := style(x, z); var m: String = d.wall[st]; var tint: Color = d.tint[st]
	var vis := false
	for k in 4:
		var nx: int = x + DIRS[k][0]; var nz: int = z + DIRS[k][1]
		var nc := rc(nx, nz); var e := edge(x, z, k)
		if nx < 0 or nz < 0 or nx >= W or nz >= H: continue
		if nc == "#":
			var oh := bh(nx, nz)
			if oh < hh: face(m, e, oh, hh, tint)
			continue
		vis = true
		if nc in ROOF:
			face("wplas" if desert() else "dconc", e, 0, 3.4, Color(1.15, 1.08, .98))
			_strip(e, 0.12, .24, 0.05, Color(.24,.21,.18))
			if bh(nx, nz) < hh: face(m, e, bh(nx, nz), hh, tint)
			continue
		face(m, e, 0.0, hh, tint)
		if not (id == "train" and e[2].z > .5 and z < 5): _facade(x, z, k, e, hh, tint)      # стену с оружием не загораживаем
	if vis or true:
		var p := Vector3(x * C, hh, z * C)
		quad("conc", p, p + Vector3(C,0,0), p + Vector3(C,0,C), p + Vector3(0,0,C), Color(0.7,0.66,0.6))

func _facade(x: int, z: int, k: int, e: Array, hh: float, tint: Color) -> void:
	var n: Vector3 = e[2]; var c: Vector3 = (e[0] + e[1]) / 2; var along: Vector3 = (e[1] - e[0]).normalized()
	var bz := desert(); var trim := Color(0.50,0.44,0.35) if bz else Color(0.42,0.45,0.5)
	_strip(e, hh - 0.14, 0.28, 0.2, trim); _strip(e, hh - 0.42, 0.1, 0.1, trim.darkened(0.15))
	_strip(e, 0.12, 0.24, 0.1, Color(0.5,0.4,0.3) if bz else Color(0.3,0.32,0.35))
	var sz := func(w: float, h: float, dep: float) -> Vector3: return Vector3(w, h, dep) if n.x == 0 else Vector3(dep, h, w)
	var i := x if n.x == 0 else z     # шаг вдоль стены
	var r := rng.randf()
	if not bz and id != "hangar" and i % 4 == 0: box("flat", c + n * 0.12 + Vector3(0, hh / 2, 0), sz.call(0.3, hh, 0.24), Color(0.35,0.38,0.42))
	if bz:
		if x % 7 < 4:       # зубцы на крыше
			for s in [-.5, .5]: box("sblk", c + along * s - n * .16 + Vector3(0, hh + .28, 0), sz.call(.52, .56, .32), tint)
		else: _strip(e, hh + .12, .24, .1, Color(.34,.25,.19))
		if (x / 7 + z / 6) % 2 == 0:      # торцы балок перекрытия
			for s in [-.5, .5]: box("wood", c + along * s + n * .2 + Vector3(0, hh - .95, 0), sz.call(.16, .18, .42), Color(.75,.5,.32), Basis.IDENTITY, true)
		face("sblk", [e[0] + n * .05, e[1] + n * .05, n], 0.0, 1.15, Color(.86,.80,.70)); _strip(e, 1.19, .10, .12, trim.darkened(.12))      # каменный цоколь
	# окна верхних этажей
	if i % 2 == 0:
		var y := 4.7
		while y + 1.1 < hh:
			var wc := c + Vector3(0, y, 0); var ww := 0.95 if bz else 1.5; var wh := 1.35 if bz else 0.9
			var wk := rng.randf(); pic("win", wc + n * 0.03, along, ww, wh, (0 if wk < .45 else (1 if wk < .9 else 2)) if bz else (3 if wk < .85 else 1))
			if bz: _arch(wc + Vector3(0, wh/2, 0), n, along, ww / 2, trim, true)
			else: box("trim", wc + n * 0.06 + Vector3(0, wh/2 + .05, 0), sz.call(ww + .24, .12, .14), trim.lightened(.22))
			box("trim", wc + n * 0.1 - Vector3(0, wh/2 + .05, 0), sz.call(ww + .3, .1, .24), trim.lightened(.22))
			for s in [-1, 1]: box("trim", wc + n * 0.05 + along * s * (ww/2 + .05), sz.call(.1, wh, .12), trim.lightened(.22))
			if bz and rng.randf() < 0.6:
				var sc: Color = [Color(0.17,0.19,0.18),Color(0.26,0.18,0.12),Color(0.20,0.22,0.16)][(x / 7 + z / 6) % 3]
				for s in [-1, 1]:
					box("wood", wc + n * 0.08 + along * s * (ww * .78), sz.call(ww * .46, wh, .07), sc * 1.8)
			y += 2.9
	# первый этаж
	if ch(x + DIRS[k][0], z + DIRS[k][1]) in SOLID: return
	if i % 2 == 1:
		if r < 0.22:
			quad_on("shut", c + n * .04 + Vector3(0,1.25,0), along, 1.7, 2.5, Color(.62,.60,.56) if bz else Color(.7,.68,.64))
			for s in [-1, 1]: box("trim", c + n * .06 + along * s * .9 + Vector3(0,1.3,0), sz.call(.12, 2.6, .14), trim.darkened(.2).lightened(.22))
			box("trim", c + n * .1 + Vector3(0,2.65,0), sz.call(1.95, .2, .24), trim.darkened(.2).lightened(.22))
		elif r < 0.42:
			pic("door", c + n * .04 + Vector3(0,1.1,0), along, 1.05, 2.2, rng.randi() % 4)
			for s in [-1, 1]: box("trim", c + n * .06 + along * s * .58 + Vector3(0,1.1,0), sz.call(.12, 2.25, .14), trim.lightened(.22))
			_arch(c + Vector3(0,2.2,0), n, along, .55, trim, false); box("flat", c + n * .1 + along * .38 + Vector3(0,1.05,0), sz.call(.05,.12,.06), Color(.8,.65,.25))
			box("glow", c + n * .1 + Vector3(0,2.55,0), sz.call(.22,.14,.14), Color(1,.85,.55))
	if bz and r > 0.42 and r < 0.6: pass
	elif r > 0.6 and r < 0.68:
		quad_on("flat", c + n * .03 + Vector3(0,1.7,0), along, .8, 1.1, CLOTH[rng.randi() % CLOTH.size()].darkened(.1)); quad_on("flat", c + n * .035 + Vector3(0,1.85,0), along, .6, .45, Color(.62,.59,.52))
	elif r > 0.68 and r < 0.78:
		box("flat", c + n * .09 + along * .7 + Vector3(0, hh/2, 0), sz.call(.12, hh, .12), Color(.45,.43,.4))
	elif not bz and r > .78 and r < .9:
		box("flat", c + n * .15 + Vector3(0,1.5,0), sz.call(.6,.9,.3), Color(.55,.58,.55)); quad_on("flat", c + n * .31 + Vector3(0,1.55,0), along, .22, .22, Color(.62,.47,.10))

## Арка над проёмом: дуга из камней и заливка (стекло или резное дерево)
func _arch(c: Vector3, n: Vector3, along: Vector3, r: float, col: Color, glass: bool) -> void:
	for i in 7:
		var a := PI * (i + .5) / 7; var o := along * cos(a) + Vector3(0, sin(a), 0); var bs := Basis(o, n.cross(o), n)
		box("trim", c + o * (r + .07) + n * .07, Vector3(.15, r * .47 + .06, .16), col if i != 3 else col.darkened(.25), bs, true)
		var p0 := along * cos(PI * i / 7) * r + Vector3(0, sin(PI * i / 7) * r, 0); var p1 := along * cos(PI * (i + 1) / 7) * r + Vector3(0, sin(PI * (i + 1) / 7) * r, 0); var f := c + n * .03
		quad("wood", f + p1, f + p0, f, f, Color(.42,.31,.22))

## Окно или дверь из атласа 2×2: k — номер ячейки
func pic(m: String, c: Vector3, along: Vector3, w: float, h: float, k: int, col := Color(1.25, 1.25, 1.25)) -> void:
	var n0: int = _b(m).v.size(); quad_on(m, c, along, w, h, col); var B := _b(m); var o := Vector2(k % 2, k / 2) * .5; var f := [Vector2(0,0), Vector2(1,0), Vector2(1,1), Vector2(0,0), Vector2(1,1), Vector2(0,1)]
	for i in 6: B.u[n0 + i] = o + f[i] * .5
func quad_on(m: String, c: Vector3, along: Vector3, w: float, h: float, col: Color) -> void:
	var a := along * w / 2; var u := Vector3(0, h / 2, 0)
	quad(m, c - a + u, c + a + u, c + a - u, c - a - u, col)

func _roofed(x: int, z: int, c: String) -> void:
	var y: float = {"r":3.4,"d":2.7,"a":4.6}[c]
	var p := Vector3(x * C, y, z * C); var hh := bh(x, z); var st := style(x, z)
	quad("wood" if desert() else "corr", p + Vector3(0,0,C), p + Vector3(C,0,C), p + Vector3(C,0,0), p, Color(0.9,0.75,0.55), 2, 2)
	for k in 4:
		var nc := rc(x + DIRS[k][0], z + DIRS[k][1]); var e := edge(x, z, k)
		if nc == "#":
			var oh := bh(x + DIRS[k][0], z + DIRS[k][1])
			if oh < hh: face(d.wall[st], e, oh, hh, d.tint[st])
		elif nc in ROOF:
			if nc == "r" and c != "r": face("wplas" if desert() else "dconc", e, y, 3.4, Color(.95,.88,.78))
		else:
			face(d.wall[st], e, y, hh, d.tint[st]); _strip(e, hh - .14, .28, .2, Color(.50,.44,.35) if desert() else Color(.30,.32,.35))
			_strip(e, y + .12, .24, .16, Color(.32,.25,.18) if desert() else Color(.42,.33,.12))
	if c == "a":          # скруглённые углы больших арок
		for k in 4:
			if rc(x + DIRS[k][0], z + DIRS[k][1]) != "#": continue
			var e := edge(x, z, k); var nn: Vector3 = e[2]; var w: Vector3 = (e[0] + e[1]) / 2; var al: Vector3 = (e[1] - e[0]) / 2
			for i in 5:
				var t0 := PI / 2 * i / 5; var t1 := PI / 2 * (i + 1) / 5; var R := 1.5
				var a0 := w - nn * R * (1 - cos(t0)) + Vector3(0, y - R + sin(t0) * R, 0); var a1 := w - nn * R * (1 - cos(t1)) + Vector3(0, y - R + sin(t1) * R, 0); var top0 := Vector3(a0.x, y, a0.z); var top1 := Vector3(a1.x, y, a1.z)
				quad("sblk", a0 - al, a0 + al, a1 + al, a1 - al, Color(1.15,1.05,.92))
				for s in [1.0, -1.0]: quad("sblk", (top0 if s > 0 else top1) + al * s, (top1 if s > 0 else top0) + al * s, (a1 if s > 0 else a0) + al * s, (a0 if s > 0 else a1) + al * s, Color(1.1,1.0,.88)); quad("sblk", (top1 if s > 0 else top0) + al * s, (top0 if s > 0 else top1) + al * s, (a0 if s > 0 else a1) + al * s, (a1 if s > 0 else a0) + al * s, Color(1.1,1.0,.88))
	quad("conc", Vector3(x*C,hh,z*C), Vector3(x*C+C,hh,z*C), Vector3(x*C+C,hh,z*C+C), Vector3(x*C,hh,z*C+C), Color(.7,.66,.6))
	if c == "r":
		if (x + z) % 2 == 0: box("wood", p + Vector3(1,-.1,1), Vector3(.18,.2,2), Color(.8,.6,.4), Basis.IDENTITY, true)
		if x % 3 == 1 and z % 3 == 1:
			box("glow", p + Vector3(1,-.26,1), Vector3(.7,.08,.22), Color(1.0,.92,.72), Basis.IDENTITY, true)

func _wall_low(m: Vector3) -> void:
	box("sblk" if desert() else "dconc", m + Vector3(0,.62,0), Vector3(2,1.24,2), Color(.95,.88,.8)); box("trim", m + Vector3(0,1.2,0), Vector3(2.05,.1,2.05), Color(.30,.23,.16) if desert() else Color(.40,.33,.14))

func _palm(m: Vector3) -> void:
	box("conc", m + Vector3(0,.35,0), Vector3(1.5,.7,1.5), Color(1,.92,.8)); box("flat", m + Vector3(0,.66,0), Vector3(1.3,.1,1.3), Color(.25,.17,.1))
	var lean := Vector3(rng.randf_range(-.1,.1),0,rng.randf_range(-.1,.1)); var p := m + Vector3(0,.7,0)
	for i in 8:
		cyl("trim", p, .19 - i*.007, .15 - i*.007, .52, Color(1.15,.86,.58) * (1.0 if i%2 else .85), 7, false); p += Vector3(0,.5,0) + lean * i * .3
	for i in 14:      # листья: изогнутые ленты с прозрачной текстурой
		var an := i * TAU / 14 * 1.618 * 2.0; var up := lerpf(.95, -.25, i / 13.0); var dir := Vector3(cos(an), 0, sin(an)); var sd := dir.cross(Vector3.UP); var L := rng.randf_range(2.0, 2.7); var q := p; var v := (dir + Vector3.UP * up).normalized(); var W2 := .52
		for k in 5:
			var q2 := q + v * L / 5; var v2 := (v + Vector3(0, -.36, 0)).normalized(); var n0: int = _b("frond").v.size(); quad("frond", q - sd * W2, q2 - sd * W2, q2 + sd * W2, q + sd * W2, Color(.95, .95, .9)); var B := _b("frond"); var o := [Vector2(k,0), Vector2(k+1,0), Vector2(k+1,1), Vector2(k,0), Vector2(k+1,1), Vector2(k,1)]
			for j in 6: B.u[n0 + j] = Vector2(o[j].x / 5.0, o[j].y); B.n[n0 + j] = (v.cross(sd) * .4 + Vector3.UP).normalized()
			q = q2; v = v2

func _container(x: int, z: int, c: String) -> void:
	for lv in (2 if c == "K" else 1):
		# цвет одинаков у блока из трёх клеток
		var horiz := ch(x-1,z) == c or ch(x+1,z) == c
		var gi := (x / 3 + z * 5 if horiz else z / 3 + x * 5) + lv * 7
		var col: Color = PAINT[absi(gi * 7 + 3) % PAINT.size()]; var y0 := lv * 2.6
		for k in 4:
			if ch(x + DIRS[k][0], z + DIRS[k][1]) == c: continue
			var e := edge(x, z, k); var n: Vector3 = e[2]; var al: Vector3 = (e[1]-e[0]).normalized()
			face("corr", e, y0 + .04, y0 + 2.56, col * 1.55)
			_strip(e, y0 + .1, .2, .05, col.darkened(.35)); _strip(e, y0 + 2.5, .16, .05, col.darkened(.35))
			var endcap := (n.x != 0) == horiz
			if endcap:
				for s in [-.62,-.22,.22,.62]: box("flat", (e[0]+e[1])/2 + n*.06 + al*s + Vector3(0,y0+1.3,0), Vector3(.05,2.2,.05), Color(.75,.75,.75))
			var q := (x if horiz else z) % 3
			if not endcap and q == 0: box("flat", e[0] + n*.02 + al*.05 + Vector3(0,y0+1.3,0), Vector3(.12,2.55,.12), col.darkened(.35))
			if not endcap and q == 1: quad_on("flat", (e[0]+e[1])/2 + n*.03 + Vector3(0,y0+1.6,0), al, .62, .3, Color(.62,.63,.60)); quad_on("flat", (e[0]+e[1])/2 + n*.035 + Vector3(0,y0+1.66,0), al, .46, .06, col.darkened(.4)); quad_on("flat", (e[0]+e[1])/2 + n*.035 + Vector3(0,y0+1.54,0), al, .3, .05, Color(.2,.21,.22))
		if lv == 0 or c == "K":
			var p := Vector3(x*C, y0+2.6, z*C); quad("corr", p, p+Vector3(C,0,0), p+Vector3(C,0,C), p+Vector3(0,0,C), col * 1.3)

func _platform(x: int, z: int) -> void:
	var p := Vector3(x*C, RAMP_H, z*C); quad("slab" if not desert() else "pave", p, p+Vector3(C,0,0), p+Vector3(C,0,C), p+Vector3(0,0,C), Color(1.25,1.14,1.0) if desert() else Color(2,2,2), 2, 2)
	for k in 4:
		var c := ch(x + DIRS[k][0], z + DIRS[k][1])
		if c in ["p","P","#"]: continue
		var e := edge(x, z, k); face("sblk" if desert() else "dconc", e, 0, RAMP_H, Color(1.1,1.0,.9))
		if not c in ["^","v","<",">"]: _strip(e, RAMP_H - .06, .13, .1, Color(.48,.42,.34) if desert() else Color(.45,.36,.12))

func _ramp(x: int, z: int, c: String) -> void:
	var p := _ramp_pts(x, z, c); quad("slab" if not desert() else "herr", p[0], p[1], p[2], p[3], Color(1.6,1.45,1.25) if desert() else Color(1.8,1.8,1.8), 2, 2)
	var dn := func(v: Vector3) -> Vector3: return Vector3(v.x, 0, v.z)
	for i in 4:
		var a: Vector3 = p[(i+1)%4]; var b: Vector3 = p[i]
		if a.y + b.y > .01: quad("sblk" if desert() else "dconc", a, b, dn.call(b), dn.call(a), Color(1.1,1,.9))
		if a.y + b.y > .01: quad("sblk" if desert() else "dconc", b, a, dn.call(a), dn.call(b), Color(1.1,1,.9))

func _sites() -> void:
	for s in sites:
		var r: Rect2 = s.rect; var col := Color(.62,.36,.12)
		for x in range(int(r.position.x), int(r.end.x), 2):
			for zz in [r.position.y, r.end.y]:
				if ch(x/2, int(zz/2)) in [".","p"]: box("flat", Vector3(x+.6, (RAMP_H if ch(x/2,int(zz/2)) == "p" else 0.0)+.012, zz), Vector3(1.1,.02,.14), col)
		for z in range(int(r.position.y), int(r.end.y), 2):
			for xx in [r.position.x, r.end.x]:
				if ch(int(xx/2), z/2) in [".","p"]: box("flat", Vector3(xx, (RAMP_H if ch(int(xx/2),z/2) == "p" else 0.0)+.012, z+.6), Vector3(.14,.02,1.1), col)

func _wires() -> void:
	# провода между домами через проходы
	for z in range(3, H - 3, 3):
		var x := 1
		while x < W - 1:
			if ch(x,z) == "#" and ch(x+1,z) != "#":
				var x2 := x + 1
				while x2 < W and ch(x2,z) != "#": x2 += 1
				var n := x2 - x - 1; var ok := n >= 3 and n <= 9
				for q in range(x+1, x2):
					if ch(q,z) in ["r","d","K"]: ok = false
				if ok:
					var a := Vector3((x+1)*C, minf(bh(x,z), 7.0) - .9, z*C + 1); var b := Vector3(x2*C, minf(bh(x2,z),7.0) - .9, z*C + 1); var pv := a; var seg := n * 2
					for i in range(1, seg + 1):
						var t := float(i)/seg; var p := a.lerp(b,t) - Vector3(0, sin(t*PI) * n * .13, 0); var m := (p+pv)/2; var L := pv.distance_to(p)
						box("flat", m, Vector3(L,.025,.025), Color(.08,.08,.08), Basis(Vector3(0,0,1), atan2(p.y-pv.y, p.x-pv.x)))
						pv = p
				x = x2
			else: x += 1

func _skyline() -> void:
	var cx := W * C / 2; var cz := H * C / 2
	if desert():
		for q in [Vector3(-10,0,cz), Vector3(W*C+12,0,cz*.6)]:
			box("plB", q + Vector3(0,9,0), Vector3(4,18,4), Color(1,.92,.78)); box("flat", q + Vector3(0,17,0), Vector3(5.2,.5,5.2), Color(.9,.82,.66), Basis.IDENTITY, true)
			cyl("plB", q + Vector3(0,18,0), 1.5, 1.4, 5, Color(1,.94,.82), 12); cyl("flat", q + Vector3(0,23,0), 1.8, 0.0, 3.2, Color(.30,.32,.30), 12)
		var dm := Vector3(cx, 0, -14); box("plA", dm + Vector3(0,6,0), Vector3(22,12,12), Color(1,.9,.74))
		for i in 6:
			var a0 := i * PI/12; var a1 := (i+1) * PI/12; cyl("flat", dm + Vector3(0,12+sin(a0)*6,0), cos(a0)*6, cos(a1)*6, (sin(a1)-sin(a0))*6, Color(.40,.37,.31), 16, i == 5)
	else:
		for i in 9:
			var a := TAU * i / 9 + .3; var q := Vector3(cx + cos(a)*(cx+26), 0, cz + sin(a)*(cz+26)); var hh := 12 + (i*37%11); box("conc", q + Vector3(0,hh/2.0,0), Vector3(14,hh,12), Color(.6,.65,.72))
	if id == "port":
		for q in [Vector3(cx-22,0,-12), Vector3(cx+24,0,-14), Vector3(W*C+14,0,cz)]:
			var c := Color(.86,.42,.1)
			for sx in [-4,4]:
				for sz in [-3,3]: box("flat", q + Vector3(sx,12,sz), Vector3(.8,24,.8), c)
			box("flat", q + Vector3(0,24,0), Vector3(10,1.4,8), c, Basis.IDENTITY, true); box("flat", q + Vector3(0,26,8), Vector3(2,1.6,42), c, Basis.IDENTITY, true); box("flat", q + Vector3(0,29,0), Vector3(1,7,1), c)
			for s in [-1,1]: box("flat", q + Vector3(0,29.5,s*8), Vector3(.25,.25,17), c, Basis(Vector3(1,0,0), s*.38), true)
			box("flat", q + Vector3(0,23,14), Vector3(3,2.4,3), Color(.85,.85,.85), Basis.IDENTITY, true)

## Тканевые навесы над площадями: тень на земле и цвет
func _sails() -> void:
	for q in d.get("sails", []):
		var p: Array = []; var y: float = q[4]
		for o in [[0,0,0.0],[1,0,.9],[1,1,0.0],[0,1,.9]]: p.append(Vector3((q[0] + o[0] * q[2]) * C, y + o[2], (q[1] + o[1] * q[3]) * C))
		var N := 6; var P := func(i: int, j: int) -> Vector3: var u := float(i) / N; var v := float(j) / N; return p[0].lerp(p[1], u).lerp(p[3].lerp(p[2], u), v) - Vector3(0, sin(u * PI) * sin(v * PI) * .7, 0)
		for i in N:
			for j in N: quad("canvas", P.call(i, j), P.call(i + 1, j), P.call(i + 1, j + 1), P.call(i, j + 1), (q[5] as Color) * 1.9)
