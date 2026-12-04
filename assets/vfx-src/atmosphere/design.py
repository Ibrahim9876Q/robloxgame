"""Blender geometry for the Phase 11 atmosphere library. Units are Roblox studs."""
from math import cos, pi, sin, tau
from mathutils import Matrix, Vector

PALETTES = {
    "obsidian": ((33, 34, 51), 0.02, 1.0),
    "indigo": ((82, 91, 129), 0.04, 1.0),
    "silver": ((168, 180, 203), 0.08, 1.0),
    "gold": ((228, 173, 105), 0.13, 1.0),
    "pale_gold": ((253, 220, 156), 0.46, 1.0),
    "ice": ((172, 228, 246), 0.65, 1.0),
    "pink": ((231, 150, 208), 0.43, 1.0),
    "violet": ((146, 111, 212), 0.28, 1.0),
    "purple": ((101, 83, 155), 0.07, 1.0),
    "white": ((252, 243, 246), 1.1, 1.0),
    "crystal_light": ((167, 220, 242), 0.14, 0.36),
    "crystal_mid": ((117, 158, 214), 0.08, 0.34),
    "crystal_dark": ((77, 118, 172), 0.07, 0.34),
    "veil": ((130, 109, 236), 0.64, 0.46),
    "mist": ((178, 128, 229), 0.81, 0.52),
    "pearl": ((221, 212, 251), 0.93, 0.48),
    "ion": ((125, 223, 244), 0.75, 1.0),
    "aurora": ((90, 102, 145), 0.60, 0.54),
}

class Layer:
    def __init__(self, name):
        self.name = name
        self.vertices = []
        self.faces = []
        self.colors = []
        self.vertex_colors = None

    def add(self, vertices, faces, color, transform=None):
        start = len(self.vertices)
        self.vertices.extend(tuple(transform @ Vector(v)) if transform is not None else tuple(v) for v in vertices)
        self.faces.extend(tuple(start + i for i in face) for face in faces)
        self.colors.extend([color] * len(faces) if isinstance(color, str) else color)

    def lathe(self, profile, sides, color, transform=None, angle=0):
        vertices = [(r*cos(t*tau/sides+angle), r*sin(t*tau/sides+angle), z) for z,r in profile for t in range(sides)]
        faces = [tuple(range(sides-1,-1,-1))]
        for j in range(len(profile)-1):
            a, b = j*sides, (j+1)*sides
            faces.extend((a+i,a+(i+1)%sides,b+(i+1)%sides,b+i) for i in range(sides))
        faces.append(tuple(range((len(profile)-1)*sides,len(profile)*sides)))
        self.add(vertices, faces, color, transform)

    def tube(self, points, width, color, sides=5, closed=False):
        points = [Vector(p) for p in points]
        count = len(points)
        vertices = []
        for i,p in enumerate(points):
            tangent = (points[(i+1)%count if closed else min(i+1,count-1)] -
                       points[(i-1)%count if closed else max(i-1,0)]).normalized()
            across = tangent.cross(Vector((0,0,1)))
            if across.length_squared < 0.04:
                across = tangent.cross(Vector((0,1,0)))
            across.normalize()
            up = tangent.cross(across).normalized()
            radius = width if isinstance(width, (int,float)) else width[i]
            vertices.extend(p+radius*(across*cos(j*tau/sides)+up*sin(j*tau/sides)) for j in range(sides))
        faces = []
        for i in range(count if closed else count-1):
            a,b = i*sides, ((i+1)%count)*sides
            faces.extend((a+k,a+(k+1)%sides,b+(k+1)%sides,b+k) for k in range(sides))
        if not closed:
            faces.extend([tuple(range(sides-1,-1,-1)), tuple(range((count-1)*sides,count*sides))])
        self.add(vertices, faces, color)

    def band(self, z, inner, outer, half_depth, color, sides=36, angle=0, arc=tau, transform=None):
        closed = abs(arc-tau) < 0.001
        n = sides if closed else sides+1
        vertices = []
        for i in range(n):
            a = angle + arc*i/sides
            vertices.extend((r*cos(a),r*sin(a),z+h*half_depth) for r,h in ((inner,-1),(outer,-1),(outer,1),(inner,1)))
        faces = []
        for i in range(sides):
            a,b = i*4, ((i+1)%n)*4
            faces.extend((a+j,b+j,b+(j+1)%4,a+(j+1)%4) for j in range(4))
        if not closed:
            faces.extend([(0,1,2,3), tuple(range(n*4-1,n*4-5,-1))])
        self.add(vertices, faces, color, transform)


def shape_pose(offset=(0,0,0), y=0, x=0, z=0):
    return Matrix.Translation(Vector(offset)) @ Matrix.Rotation(z,4,"Z") @ Matrix.Rotation(y,4,"Y") @ Matrix.Rotation(x,4,"X")


def cuboid(layer, offset, sizes, angles, color):
    x,y,z=(i/2 for i in sizes)
    points=[(a*x,b*y,c*z) for c in (-1,1) for a,b in ((-1,-1),(1,-1),(1,1),(-1,1))]
    faces=[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
    layer.add(points,faces,color,shape_pose(offset,*angles))


def gem(layer, offset, width, height, color, angle=0, tilt=0):
    facet = [color] + [color if i % 3 else "silver" for i in range(18)] + [color]
    layer.lathe([(-height*.5,width*.07),(-height*.32,width),(.24*height,.8*width),(.5*height,width*.035)],
                6,facet,shape_pose(offset,tilt,x=tilt*.45,z=angle))


def crystal():
    glass, light = Layer("crystal_shell"), Layer("crystal_core")
    for center, width, height, lean, angle in (
        ((-.11,0,.05),.51,2.52,.18,.22), ((-.63,.12,-.18),.28,1.79,-.5,.39),
        ((.57,.17,-.29),.3,1.62,.4,.12), ((.33,-.39,-.47),.22,1.15,.27,.43),
    ):
        pose=shape_pose(center,lean,x=lean*.38,z=angle)
        profile=[(-.53*height,.035),(-.27*height,width),(.2*height,width*.84),(.56*height,.026)]
        facets=["crystal_mid"]+["crystal_light","crystal_mid","crystal_dark","crystal_light","crystal_mid","crystal_dark"]*3+["crystal_light"]
        glass.lathe(profile,6,facets,pose)
        light.lathe([(-.43*height,.025),(-.24*height,width*.22),(.29*height,width*.29),(.52*height,.014)],
                    6,"ice" if width>.4 else "white",pose)
        for i in (0,2,4):
            a=i*tau/6
            tips=[pose @ Vector((width*.32*cos(a),width*.32*sin(a),-.46*height)),
                  pose @ Vector((width*.79*cos(a),width*.79*sin(a),-.32*height)),
                  pose @ Vector((width*.92*cos(a),width*.92*sin(a),-.25*height))]
            light.tube(tips,[.011,.025,.013],"pale_gold",5)
    return glass, light


def engraved_ring():
    layer=Layer("ring")
    profile=[(-.12,1.02),(-.095,1.17),(-.045,1.24),(.045,1.24),(.095,1.17),(.12,1.02)]
    # Hollow band with an inner bevel and outer bevel made in one closed section.
    profile += [(.085,.91),(-.085,.91)]
    count=40
    vertices=[(radius*cos(i*tau/count),radius*sin(i*tau/count),z) for i in range(count) for z,radius in profile]
    faces=[(i*8+j,i*8+(j+1)%8,((i+1)%count)*8+(j+1)%8,((i+1)%count)*8+j) for i in range(count) for j in range(8)]
    layer.add(vertices,faces,["gold","silver","indigo","silver","gold","obsidian","violet","obsidian"]*count)
    for side in (-1,1):
        for mark in range(8):
            a=mark*tau/8
            radial=Vector((cos(a),sin(a),0))
            cross=Vector((-sin(a),cos(a),0))
            center=radial*1.077+Vector((0,0,side*.123))
            offsets=((-.052,-.055),(.057,0),(-.052,.055),(-.023,0),(-.052,-.055))
            if mark % 2 == 1:
                offsets = ((-.045,-.06),(.051,-.025),(-.04,.012),(.05,.059))
            layer.tube([center+r*radial+t*cross for r,t in offsets], .017, "pale_gold" if mark%2==0 else "ice", 4)
    for i in range(4):
        a=pi/4+i*pi/2
        gem(layer,(1.3*cos(a),1.3*sin(a),0),.092,.32,"ice",angle=a,tilt=.52)
    return (layer,)


def rune():
    layer=Layer("rune")
    for side in (-1,1):
        pts=[(.51*side,0,.89),(.29*side,0,.6),(.61*side,0,.16),(.42*side,0,-.36),(.13*side,0,-.53)]
        layer.tube(pts,[.055,.097,.122,.103,.045],"ice",6)
        layer.tube([(.84*side,0,-.15),(.75*side,0,-.47),(.48*side,0,-.73)], [.033,.056,.022],"gold",5)
        gem(layer,(.8*side,0,.42),.068,.28,"violet",tilt=side*.25)
    layer.tube([(0,0,.73),(0,0,.12),(0,0,-.83)], [.063,.115,.06],"pale_gold",6)
    layer.tube([(-.36,0,-.095),(0,0,.27),(.36,0,-.095),(0,0,-.41)],.059,"white",6,closed=True)
    return (layer,)


def diamond():
    layer=Layer("diamond")
    layer.lathe([(-1.01,.016),(-.45,.22),(0,.48),(.42,.26),(1.05,.014)], 8,
                ["indigo"]+["ice","silver","violet","indigo","pink","violet","ice","silver"]*4+["ice"],angle=pi/8)
    for i in range(4):
        a=i*pi/2
        r=Vector((cos(a),sin(a),0))
        z=Vector((0,0,1))
        layer.tube([r*.14-z*.67,r*.46-z*.25,r*.54+z*.04,r*.4+z*.43,r*.12+z*.72],
                   [.018,.032,.043,.026,.018], "pale_gold" if i%2==0 else "ice",5)
    layer.band(0,.52,.61,.034,"gold",28,angle=pi/8)
    return (layer,)


def sphere(layer, radius, colors, sides=36, rows=16):
    vertices=[(0,0,-radius)]
    for j in range(1,rows):
        for i in range(sides):
            lng=i*tau/sides
            base = -pi/2+j*pi/rows
            lat = base + cos(base)**2 * (.037*sin(lng*3+base*6) + .017*cos(lng*7-base*10))
            drift=0.012*sin(lng*4+lat*5)*cos(lat)**2
            r=radius*(1+drift)
            vertices.append((r*cos(lat)*cos(lng), r*cos(lat)*sin(lng), r*sin(lat)))
    vertices.append((0,0,radius))
    north=len(vertices)-1
    faces, pigment=[],[]
    for i in range(sides):
        faces.append((0,1+(i+1)%sides,1+i))
        pigment.append(colors[0])
        for j in range(rows-2):
            a=1+j*sides+i
            b=1+j*sides+(i+1)%sides
            faces.append((a,b,b+sides,a+sides))
            stripe=min(len(colors)-1,int((j+1)*len(colors)/(rows-1)))
            pigment.append(colors[stripe])
        a=north-sides+i
        b=north-sides+(i+1)%sides
        faces.append((a,b,north))
        pigment.append(colors[-1])
    layer.add(vertices,faces,pigment)


def planet():
    globe, rings = Layer("planet_globe"), Layer("planet_rings")
    colors=["indigo","purple","violet","silver","pink","violet","ice","violet","pink","silver","purple","ice","violet","indigo"]
    sphere(globe,.91,colors)
    tilt=shape_pose(x=.22,y=-.16)
    for inner,outer,depth,color in ((1.15,1.29,.012,"purple"),(1.31,1.4,.017,"ice"),
                                    (1.42,1.52,.025,"violet"),(1.53,1.68,.016,"silver"),
                                    (1.73,1.77,.013,"pale_gold")):
        rings.band(0,inner,outer,depth,color,28,transform=tilt)
    for index in range(6):
        start=index*tau/6+.13
        rings.band(.029,1.53,1.58,.009,"white",4,angle=start,arc=.37,transform=tilt)
    for a,r in ((.64,1.68),(3.9,1.43),(4.98,1.75)):
        p=tilt @ Vector((cos(a)*r,sin(a)*r,.029))
        gem(rings,p,.06,.17,"ice",angle=a,tilt=.5)
    return globe,rings


def lantern():
    case, light=Layer("lantern_frame"),Layer("lantern_glow")
    case.lathe([(-.83,.18),(-.79,.32),(-.68,.5),(-.57,.54),(-.53,.46)],8,"gold",angle=pi/8)
    case.lathe([(.51,.48),(.58,.56),(.67,.53),(.81,.32),(.87,.16)],8,"indigo",angle=pi/8)
    light.lathe([(-.54,.35),(-.42,.4),(.37,.42),(.54,.31)],8,
               ["gold"]+["pale_gold","white","pale_gold","pink","pale_gold","white","pale_gold","pink"]*3+["white"],angle=pi/8)
    for z,r in ((-.53,.48),(.5,.48),(.702,.48),(-.7,.42)):
        case.band(z,r,r+.037,.022,"pale_gold",16)
    for i in range(8):
        a=pi/8+i*pi/4
        r=Vector((cos(a),sin(a),0))
        t=Vector((-sin(a),cos(a),0))
        y=Vector((0,0,1))
        case.tube([.42*r-.57*y,.53*r-.33*y,.53*r+.3*y,.48*r+.53*y],.038,"gold",5)
        if i%2==0:
            case.tube([.5*r+.24*y,.53*r+.12*t,.5*r-.24*y,.53*r-.12*t],.022,"pale_gold",5,closed=True)
    case.tube([(.18*cos(i*tau/14),0,.99+.15*sin(i*tau/14)) for i in range(14)],.035,"gold",6,closed=True)
    case.tube([(0,0,-.74),(.034,0,-1.02),(.07,0,-1.22)],.03,"gold",5)
    gem(case,(.085,0,-1.24),.079,.25,"pink",tilt=-.21)
    return case,light


def star():
    layer=Layer("star")
    for angle,scale in ((0,1),(pi/4,.52)):
        pose=shape_pose(y=.3 if angle else 0,z=angle)
        perimeter=[]
        for i in range(8):
            a=i*pi/4
            extent=(1 if i%2==0 else .27)*scale
            perimeter.append((cos(a)*extent,sin(a)*extent*(1.4 if not angle else 1),0))
        face0=[(8,i,(i+1)%8) for i in range(8)]
        face1=[(9,(i+1)%8,i) for i in range(8)]
        layer.add(perimeter+[(0,0,scale*.22),(0,0,-scale*.22)],
                  face0+face1,["white","pale_gold"]*8,pose)
    return (layer,)


def nebula():
    layer=Layer("nebula_shell")
    for j in range(5):
        steps=38
        point_rows=[]
        for i in range(steps+1):
            u=i/steps
            angle=-1.12*pi+u*(1.12*pi+j*.17)
            radius=.85+j*.185+.11*sin(angle*3+j*.83)
            fade=.022+.126*sin(pi*u)**1.25
            for k in (-1,0,1):
                r=radius+fade*k
                point_rows.append((1.5*r*cos(angle),.52*r*sin(angle),.30*sin(angle*2+j*.83)+j*.11 + .1*sin(pi*u)*(1-abs(k))))
        side_colors=("veil","mist","pearl","veil","mist")
        faces=[(i*3+k,(i+1)*3+k,(i+1)*3+k+1,i*3+k+1) for i in range(steps) for k in range(2)]
        layer.add(point_rows,faces,[side_colors[j] if k%2==0 else "mist" for k in range(len(faces))])
    return (layer,)


def orbit_ribbon():
    layer=Layer("orbit_ribbon")
    for j in range(3):
        vertices=[]
        steps=38
        for i in range(steps+1):
            u=i/steps
            a=u*4.9+j*.54
            width=(.012+sin(pi*u)**.67*.13)*(1-.52*u)*(1-.18*j)
            bend=sin(a)*sin(pi*u)**.78*.63
            lift=cos(a)*sin(pi*u)**.85*.31
            for k in (-1,0,1):
                vertices.append((bend+width*k+(.13*j-.14)*sin(pi*u), .15-4.9*u,
                                 lift+(.08*j+width*.28*(1-abs(k)))*sin(pi*u)))
        faces=[(i*3+k,(i+1)*3+k,(i+1)*3+k+1,i*3+k+1) for i in range(steps) for k in range(2)]
        layer.add(vertices,faces,[("white","ion","violet")[j] if k<36 else ("ion","violet","purple")[j] for k in range(len(faces))])
    gem(layer,(0,.02,0),.12,.24,"white",tilt=.42)
    return (layer,)


def aurora():
    layer = Layer("aurora_curtain")
    layer.vertex_colors = []
    night = (13, 14, 26)
    spectrum = ((81, 65, 134), (74, 136, 128), (81, 109, 160), (124, 70, 124))
    steps = 48
    for band, band_light in enumerate((1.0, 0.76, 0.52)):
        vertices = []
        for i in range(steps+1):
            u = i / steps
            fade = sin(pi * u)
            taper = .026 + .974 * fade ** .84
            wave = sin(u * tau * 1.1 + .48)
            segment = min(2, int(u * 3))
            blend = u * 3 - segment
            tint = [a + (b - a) * blend for a, b in zip(spectrum[segment], spectrum[segment + 1])]
            for edge, edge_light in ((0, .24), (.5, 1.0), (1, .34)):
                vertices.append((
                    (u - .5) * 4.8,
                    (.25 * sin(u * tau * 1.6 + band * .36) + band * .08) * taper,
                    .19 * wave + (.08 + band * .07 + (.13 + band * .055) * edge) * taper,
                ))
                strength = fade ** 1.35 * band_light * edge_light
                layer.vertex_colors.append(tuple(round(a + (b - a) * strength) for a, b in zip(night, tint)))
        faces = [(i*3+k, (i+1)*3+k, (i+1)*3+k+1, i*3+k+1) for i in range(steps) for k in range(2)]
        layer.add(vertices, faces, "aurora")
    return (layer,)


def petal():
    layer=Layer("petal")
    steps=14
    vertices=[]
    for i in range(steps+1):
        u=i/steps
        width=.008+.29*sin(pi*u)**.8*(.8+.26*u)
        bend=.17*sin(pi*u)
        for k in (-1,0,1):
            vertices.append((bend+width*k,1.37*(u-.5),.22*sin(pi*u)+.19*u*u-.09*abs(k)*sin(pi*u)))
    faces=[(i*3+k,(i+1)*3+k,(i+1)*3+k+1,i*3+k+1) for i in range(steps) for k in range(2)]
    layer.add(vertices,faces,["pink" if i%2==0 else "violet" for i in range(len(faces))])
    return (layer,)


DESIGNS = {
    "crystal": crystal,
    "engraved_ring": engraved_ring,
    "rune": rune,
    "diamond": diamond,
    "ringed_planet": planet,
    "lantern": lantern,
    "star": star,
    "nebula_shell": nebula,
    "orbit_ribbon": orbit_ribbon,
    "aurora_curtain": aurora,
    "petal": petal,
}
