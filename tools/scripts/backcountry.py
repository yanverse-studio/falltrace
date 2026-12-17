"""Low-frequency relief beyond the trail. The water and far bank are real
geometry; they shift against the high peaks as the rider enters a hairpin.
"""
import numpy as np
from scipy.ndimage import map_coordinates
from ridge import (START, POST, CHUNK, COURSE, ZONE, BASEX, BASEZ, POOL_Y,
                   X, Y, Z, Model, sample, smooth, grid_f, unit, yaw)


def chalet(snowy, variant):
    """A single shared low-detail cabin. The buried stone floor fits the slope."""
    house = Model()
    wall = ['dfbc86','f0d5b8','b86e48'][variant]
    roof = 'e7f4f4' if snowy else ['9b372a','6c3a29','464d52'][variant]
    house.box('paint', -Y*3., (9.7, 12., 6.6), '594f43')
    house.box('paint', Y*3.6, (9.8, 4.8, 6.7), wall)
    for side in [-1,1]:
        left = -X*5.67 + Y*5.51 + Z*side*4.53
        top = -X*5.67 + Y*8.73
        face = [left,left+X*11.34,top+X*11.34,top][::side]
        house.quad('paint',*face,roof,norm=unit(Y+Z*side*.72))
        gable = X*side*4.9 + Y*5.96
        house.add('paint', [gable-Z*3.32,gable+Z*3.32,gable+Y*2.76][::-side], [(0,1,2)], X*side,col=wall)
        for off in [-3,0,3]:
            house.box('paint',X*off+Y*3.84+Z*side*3.37,(1.29,1.73,.12),'3d4547')
    house.box('paint',Y*8.3+X*2.6-Z*1.55,(1.03,3.6,1.01),'534845')
    return house


def beacon():
    """A distant navigation light on its own rocky skerry, seen across the inlet."""
    out = Model()
    rng = np.random.default_rng(6326)
    for x,y,z,r in [(0,1,0,21),(-15,-2,9,9),(11,-2,15,14),(6,-2,-13,11),(-10,-1,-14,9)]:
        a = np.linspace(0.,2*np.pi,20)
        radius = np.array([1.29,1.,.77,.64,.49,.01])[:,None]
        ring = radius*r*rng.uniform(.77,1.14,(6,20))
        ht = np.array([-.85,-.14,.13,.29,.43,.48])[:,None]*r + rng.normal(0.,.77,ring.shape)
        grid = np.stack([x+np.cos(a)*ring, y+ht, z-np.sin(a)*ring*.81],axis=2)
        grid[:,-1] = grid[:,0]
        out.add('massif',grid,grid_f(len(a),5))
    out.rod('paint',Y*8,Y*11,6.5,'51453e',16,5.3)
    for j in range(5):
        out.rod('paint',Y*(11+j*6),Y*(17+j*6),4.8-.45*j,
                'f5f0dc' if j%2==0 else 'c13225',16,4.35-.45*j)
        for a in np.arange(0.,6.27,np.pi/2.):
            out.box('paint', Y*(14.+6.*j)+(yaw(a)@X)*(4.58-.45*j),
                    (.24,1.55,.72),'1f373c',yaw(a))
    out.rod('paint',Y*40.8,Y*42,4.,'202b32',16)
    out.rod('reflect',Y*42,Y*45,2.46,'ffcf75',14)
    out.rod('paint',Y*45,Y*48,3.66,'922825',16,.3)
    out.rod('paint',Y*47,Y*52,.15,'323839',6)
    out.ring('paint',Y*43.37,Y,3.92,.11,'273442',24,4)
    for a in np.arange(0.,6.27,np.pi/4):
        side = (yaw(a)@X)*2.46
        out.rod('paint',Y*42+side,Y*45+side,.17,'2b3839',5)
        out.rod('paint',Y*42+side*1.59,Y*43.4+side*1.59,.1,'273442',5)
    return out


def cutter():
    boat = Model()
    boat.bulb('paint',Y*.09,np.array([6.,1.27,1.66]),'50392e',s=9,h=4)
    boat.rod('paint',Y,Y*14.,.12,'eef3e5',5)
    boat.add('paint',[Y*2.,Y*13.9,-X*5.6+Y*1.86],[(0,1,2)],Z,col='fffbe6')
    boat.add('paint',[X*.74+Y*2.,X*5.2+Y*2.3,X*.32+Y*11.],[(0,1,2)],Z,col='f99032')
    return boat


def watershed(lib):
    # Extend the basin past both ends of the trail. One piece covers eight
    # course sections. Share edge samples *and* normals between pieces.
    span = 8 * CHUNK
    stations = np.arange(START - span, POST + 2 * span + 1, 8.)
    beyond = stations - np.clip(stations, START, POST)
    axis = sample(BASEX, stations)
    z = sample(BASEZ, stations) - beyond
    level = sample(POOL_Y, stations)
    assert np.all(np.diff(z) < 0)
    parts = {}
    if ZONE in (0,2):
        for j in range(3):
            lib.add('chalet%d'%j, chalet(ZONE==2,j))
    if ZONE == 1:
        lib.add('beacon', beacon())
        lib.add('cutter', cutter())

    def emit(material, positions, normals, colors, tex):
        cols = positions.shape[1]
        for i in range(0, len(stations)-1, span//8):
            k = int(stations[i] // CHUNK)
            section = parts.setdefault(k, Model())
            sl = slice(i, i+span//8+1)
            section.add(material, positions[sl], grid_f(cols, len(stations[sl])-1),
                        normals[sl], tex[sl], colors[sl].reshape(-1, 4))

    def surface(dx, h):
        p = np.stack(np.broadcast_arrays(axis[:, None]+dx, h, z[:, None]), axis=-1)
        n = unit(np.cross(np.gradient(p, axis=1), np.gradient(p, axis=0)))
        return p, n

    x = np.linspace(-369., 369., 37)
    water, up = surface(x, level[:, None])
    shade = np.ones((*water.shape[:2], 4))
    # The water in the shadow of the near ridge and the opposite bank
    # reflects the darker rock. Leave highlights out on the broader reaches.
    shade[:, :, 0] = smooth(9., 68., abs(x)) * smooth(235., 109., abs(x))
    shade[:, :, 1] = np.clip(1.-np.abs(np.gradient(level, z))[:, None]*1.8, 0., 1.)
    emit('lake', water, up, shade, water[:, :, [0, 2]] * .091)

    for side in [-1, 1]:
        rng = np.random.default_rng(777 + COURSE*247 + side*127)
        r = np.r_[57.:250.:9., 260.:440.:18., 453.:690.:34.]
        if side < 0:
            r = r[::-1]
        dx, t = np.meshgrid(r*side, stations)

        def field(scale):
            base = rng.normal(size=(72, 89))
            return map_coordinates(base, [t/scale, dx/scale], order=3, mode='grid-wrap')

        # Peninsulas and small islands break the direct reflection of the
        # skyline. Smaller ridges never reach the height of the remote massif.
        big, mid, small, grit = [field(sc) for sc in (169., 72., 31., 13.)]
        shore = [139., 174., 154., 113.][ZONE] + 26.*big + 19.*mid
        d = r - shore
        shoulder = smooth(-58., 24., d)
        rise = smooth(-20., 139., d)
        foot = (17.+9.*mid+6.*small+2.*grit)*shoulder - 11.
        spine = (.43 + .28*big + .23*mid - .123*np.abs(small) + .036*grit)
        spine = np.clip(spine+.22, .01, 1.34)
        if ZONE == 3:
            # Differential erosion, with a harder flat cap above the talus.
            spine = .15 + .79*smooth(.63, .84, spine) + .074*mid
        h = foot + rise*(16.+[61., 117., 119., 104.][ZONE]*spine)
        h += smooth(257., 365., r)*22.
        h -= (1.-smooth(61., 98., r))*36.
        h -= smooth(400., 680., r)*137.
        if ZONE == 1:
            # The coastline opens out to sea, then folds back into a fjord.
            coast = smooth(.08,.84,np.cos((t-217.)*.006+COURSE*.041)*side)
            h -= coast * smooth(115.,210.,r) * 162.
        # Close the far reach gradually so a water plane cannot end in view.
        h=np.maximum(h,-32.+smooth(260.,355.,r)*(49.+4.*small))
        p, n = surface(dx, level[:, None]+h)
        colors = np.stack((smooth(-1., 9., h), smooth(1., 130., h),
                           smooth(-1., 1., mid), np.ones_like(h)), axis=-1)
        emit('foothill', p, n, colors, p[:, :, [0, 2]]*.016)
        # Build *after* evaluating relief. Reject water, scree and steep
        # back-facing slopes instead of letting a prop stand clear of its base.
        if ZONE in (0,2):
            for s in [154, 653, 931, 1541, 1828, 2140, 2380]:
                rows = np.flatnonzero(abs(stations-s)<61.)
                sites = np.argwhere((h[rows]>2.6)&(h[rows]<28.)&
                                    (n[rows,:,1]>.835)&(r>103.)&(r<207.))
                occupied = []
                for i,j in rng.permutation(sites):
                    i = rows[i]
                    pos = p[i,j]
                    if any(np.linalg.norm(pos-old)<15. for old in occupied):continue
                    occupied.append(pos)
                    lib.place('chalet%d'%rng.integers(3),stations[i]//CHUNK,pos,
                              yaw(rng.uniform(-.43,.43)+np.pi/2),rng.uniform(.66,.98),
                              layer=5,shadow=False)
                    if len(occupied)>=7:break
        if ZONE == 1:
            for s,sign in [(242,1),(1510,-1),(2265,1)]:
                if side!=sign:continue
                i = np.argmin(abs(stations-s))
                # Don't put the boats on a rapid or on land.
                for j,name in enumerate(['beacon','cutter','cutter']):
                    waterline = np.where((r>101.) & (r<165.) & (h[i]<-5.))[0]
                    if not len(waterline):continue
                    o = p[i,waterline[len(waterline)//2]].copy()
                    o[1] = level[i]
                    if not j or abs(level[i+1]-level[i-1]) < 2.6:
                        lib.place(name,stations[i]//CHUNK,o,yaw(-.47+j*.38),layer=5,shadow=False)
                    i+=6
        if ZONE == 3:
            # Reuse the four local sandstone profiles from geography.py in
            # isolated groups, with long gaps between them, across the ravine.
            for s in [383, 990, 1818, 2305]:
                i = np.argmin(abs(stations-s-rng.uniform(-87.,87.)))
                j = np.argmin(abs(r-rng.uniform(157.,229.)))
                foot = p[i,j].copy()
                foot[1] = min(foot[1]-13.,level[i]-9.)
                ht = rng.uniform(72.,119.)
                for k,offset in enumerate([0.,-37.,44.]):
                    size = [1.,.57,.32][k]
                    scale=(rng.uniform(21.,39.)*size, ht*(.47+.53*size), 29.*size)
                    lib.place('tor%d'%rng.integers(4),stations[i]//CHUNK,
                              foot+Z*offset+X*(16.*k),yaw(.13*k),scale,
                              layer=5,shadow=False)

    for k, mesh in parts.items():
        lib.add('basin%d'%k, mesh, k, 5, False)
