"""Mechanical, wind, wildlife and water textures. Original deterministic DSP; no samples."""
from score import *

def field():
    t=tvec(2.65)
    # Split the initial small clatter and the delayed landing. Pan from hillside to trail centre.
    rubble=np.zeros((len(t),2),dtype='f')
    for i in range(188):
        q=R.exponential(.46)
        if q>2.3:continue
        z=tvec(un(.071,.32));rate=un(113,712)
        s=norm(band(noise(len(z)),209,un(2110,9110)))*.68+.51*tone(z,rate*1.8,rate,123.)+.36*osc(rate*1.67,z)
        paint(rubble,q,s*env(z,.0012,un(.015,.061)),un(-.93,-.32),un(.02,.125))
    rubble+=((.47*norm(band(noise(len(t)),57,387))+.22*norm(band(noise(len(t)),671,2600)))*env(t,.115,1.29,.59))[:,None]*np.array([1.41,.63])
    t=tvec(1.77);a=np.zeros((len(t),2),dtype='f')
    for i in range(39):
        q=([.0,.536,.877][i] if i<3 else R.exponential(.36))
        if q>1.4:continue
        z=tvec(.43);r=un(.8,1.4)
        b=norm(pan_noise(z,72.,408*r,.74));d=norm(pan_noise(z,679.,4176*r,.8))
        s=b*env(z,.00077,.12*r)[:,None]+d*env(z,.0011,.055)[:,None]*.38+(.56*tone(z,un(182,364),47*r,42.)*env(z,.0021,.099))[:,None]
        paint(a,q,s,un(-.61,-.17),[.97,.47,.26][i] if i<3 else un(.035,.14))
    t=tvec(2.95);p=norm(pan_noise(t,38,205,.36))*.76+norm(pan_noise(t,380,2010,.42))*.58+norm(pan_noise(t,3200,9100,.61))*.27
    w=(.17+.95*np.exp(-abs(t-.71)*2.21)+.47*np.exp(-abs(t-1.54)*4.16))*(.53+.47*interp(t,11.))
    wind=p*w[:,None]*np.stack([.75+.44*osc(.31,t,.95),.75-.42*osc(.31,t,.95)],axis=1)
    for key,arr,peak in [('fall',room(rubble,.165,.28),.76),('impact',np.tanh(room(a,.123,.29)),.93),('gust',wind,.78)]:
        save(key+'_l',arr.copy(),peak);save(key+'_r',arr[:,::-1].copy(),peak)
    # Paired wingbeats and feather rustles crossing the path, without a synthetic voice.
    t=tvec(2.4);wings=np.zeros((len(t),2),dtype='f')
    for j in range(7):
        offset=un(.02,.48);rate=un(.188,.288);pan=(-1)**j*un(.55,.96)
        for i in range(8):
            s=offset+i*rate
            if s>=1.94:continue
            z=tvec(.23);y=norm(band(noise(len(z)),150,310))+norm(band(noise(len(z)),687,5421))*.6
            paint(wings,s,y*(env(z,.012,.032)+.71*env(np.maximum(z-.058,0.),.009,.047)),pan*i/8.,un(.4,.91)*(1.-i*.11))
    save('wings',wings,.71)
    t=tvec(1.54);a=norm(pan_noise(t,81,474,.57))*.87+norm(pan_noise(t,630,2144,.54))*.61+norm(pan_noise(t,3250,12889,.24))*.69
    a*=((.73+.48*interp(t,26.))*(env(t,.006,.291)+.51*env(np.maximum(t-.098,0.),.018,.342)))[:,None]
    for i in range(600):
        s=R.exponential(.26)
        if s>1.31:continue
        z=tvec(.061);f=un(710.,6560.);u=tone(z,f,f*un(1.08,1.55),92.)+band(noise(len(z)),3102,11891)
        paint(a,s,u*env(z,.00067,un(.002,.011)),un(-.9,.9),un(.035,.183))
    save('splash',np.tanh(a*1.67),.86)
    t=tvec(.54);a=norm(pan_noise(t,369,4105,.93))*env(t,.007,.066)[:,None]*.51
    a+=(.5*tone(t,285.,86.,36.)*env(t,.0018,.073)+.16*osc(691.,t)*env(t,.0014,.091))[:,None]
    a+=norm(pan_noise(t,1440,6610,.66))*env(np.maximum(t-.078,0.),.028,.076)[:,None]*.45
    save('spring',a,.7)
    t=tvec(4.38);n=norm(pan_noise(t,112,421,.69))*.73+norm(pan_noise(t,511,3416,.77))*.8
    n+=norm(pan_noise(t,2417,9535,.5))*(.3+.35*interp(t,27.))[:,None]
    n*=((.59+.46*interp(t,17.))*(.7+.31*interp(t,87.)))[:,None]
    save('lp_skid',n,.81,True)
    hum=(.7*osc(266,t,.43*osc(18,t))+.4*osc(547,t)+.26*osc(1085,t)+.25*osc(1819,t))[:,None]
    save('lp_assist',hum+norm(pan_noise(t,681,3531))*.47,.42,True)

if __name__=='__main__':field()
