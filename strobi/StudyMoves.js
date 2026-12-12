.pragma library

function subject(name) {
    return ({physics:"phys",chemistry:"chem",geometry:"geo",statistics:"stats",calculus:"calc"})[name] || name
}
function supported(k) {
    return ["phys","chem","geo","discrete math","calc","stats","persian","arabic","dini","social studies"].includes(k)
}
// Tilt and lift the whole sprite, including the hands and the held object.
function motion(k,t) {
    if(t<=0 || t>=1) return [0,0,1]
    const b=Math.sin(Math.PI*t), a=2*Math.PI*t, wave=Math.sin(a*2)
    if(k==="phys") return [b*6*Math.sin(a*10),-3*b,1-.06*b]
    if(k==="chem") return [-12*b*wave, -5*b*Math.abs(wave),1-.1*b]
    if(k==="geo") return [b*18*Math.sin(a),-2*b,1-.15*b]
    if(k==="social studies") return [b*13*Math.cos(a),-3*b,1-.15*b]
    if(k==="stats") return [5*b*wave,-6*b*Math.abs(Math.sin(3*a)),1-.12*b]
    if(k==="calc") return [-9*b*Math.cos(a*2),3*b*wave,1-.12*b]
    if(k==="discrete math") return [b*9*Math.sin(a*3),-4*b,1-.18*b]
    if(k==="dini") return [4*b*Math.sin(a),-5*b,1-.13*b]
    return [b*8*wave*(k==="arabic"?-1:1),-3*b,1-.13*b]
}
function paint(c,k,t) {
    c.clearRect(0,0,160,160)
    if(t<=0 || t>=1) return
    c.save()
    c.scale(2,2)
    c.lineCap="round"; c.lineJoin="round"
    const tau=Math.PI*2, a=t*tau, ink="#202446", mint="#71ffeb", gold="#ffda5c", white="#fffbea"
    const alpha=Math.min(1,t*7,(1-t)*7)
    c.globalAlpha=alpha
    function line(v,color,w) {
        c.beginPath();c.moveTo(v[0],v[1])
        for(let i=2;i<v.length;i+=2)c.lineTo(v[i],v[i+1])
        c.lineWidth=w;c.strokeStyle=color;c.stroke()
    }
    function glow(v,col,w) {line(v,ink,w+1.6);line(v,col,w)}
    function dot(x,y,r,col) {
        c.beginPath();c.arc(x,y,r,0,tau);c.fillStyle=col;c.fill()
        c.strokeStyle=ink;c.lineWidth=1;c.stroke()
    }
    function star(x,y,r,col) {
        c.beginPath()
        for(let i=0;i<8;i++){
            const l=i%2?r*.32:r
            const px=x+l*Math.cos(i*tau/8),py=y+l*Math.sin(i*tau/8)
            if(!i)c.moveTo(px,py);else c.lineTo(px,py)
        }
        c.closePath();c.fillStyle=col;c.fill();c.strokeStyle=ink;c.lineWidth=.85;c.stroke()
    }
    function orbit(u,r){return [40+r*Math.cos(u),40+r*Math.sin(u)]}
    if(k==="phys"){
        for(let j=0;j<2;j++){
            const v=[63,28]
            for(let i=0;i<=12;i++){
                const u=-.66+(j?1:-1)*i*.25
                const r=33+Math.sin(7*a+i*4)*3
                v.push(...orbit(u,r))
            }
            line(v,"#6145de",4);line(v,"#aafaff",2);line(v,white,.8)
            star(v[26],v[27],4+Math.sin(3*a),mint)
        }
    } else if(k==="chem"){
        for(let i=0;i<9;i++){
            const u=(t*1.7+i/9)%1
            const x=61-49*u+6*Math.sin(7*u+i),y=39-32*Math.sin(u*2.35)
            const r=(3+i%3)*Math.sin(Math.PI*u)
            if(u>.84){star(x,y,5*(1-u)/.16,white);continue}
            dot(x,y,r,i%2?"#7af3fa":"#b3ffb5")
            dot(x-r*.28,y-r*.35,r*.25,white)
        }
    } else if(k==="geo" || k==="discrete math"){
        const graph=k!=="geo",n=graph?6:3,pts=[]
        for(let j=0;j<n;j++) pts.push(orbit(-Math.PI/2+j*tau/n+.28*Math.sin(a),34))
        for(let j=0;j<n;j++){
            const p=pts[j],q=pts[(j+1)%n],u=Math.min(1,Math.max(0,2*t*n-j))
            if(!u)continue
            const x=p[0]+(q[0]-p[0])*u,y=p[1]+(q[1]-p[1])*u
            glow([p[0],p[1],x,y],graph?mint:gold,1.6)
            if(!graph && u<1)star(x,y,5,white)
            if(graph && j%2===0 && t>.48){
                const end=pts[(j+2)%n]
                line([p[0],p[1],...end],white,1.3)
            }
        }
        pts.forEach((v,i)=>dot(v[0],v[1],graph?3.5+Math.sin(3*a-i):3,i%2?mint:gold))
    } else if(k==="calc"){
        const curve=[]
        for(let i=0;i<=36;i++){
            const x=i/36
            curve.push(5+70*x,22-14*Math.sin(Math.PI*x)-6*Math.sin(x*tau+a))
        }
        glow(curve,white,1.7)
        const i=Math.round(18-17*Math.cos(a)),x=curve[2*i],y=curve[2*i+1]
        const d=(curve[2*i+3]-curve[2*i-1])*2
        glow([x-9,y-d,x+9,y+d],gold,2)
        dot(x,y,3,mint)
    } else if(k==="stats"){
        const v=[]
        for(let i=0;i<7;i++){
            const x=7+i*10,h=4+13*(.5+.5*Math.sin(2*a-i*.84))
            const y=23-h
            glow([x,23,x,y],i%2?gold:mint,5)
            v.push(x,y-4)
        }
        glow(v,white,1.5)
        for(let i=0;i<v.length;i+=2)dot(v[i],v[i+1],2.2,"#ff8366")
    } else if(k==="social studies"){
        const x=40+33*Math.cos(a*2),y=40+32*Math.sin(a*2)
        for(let i=1;i<12;i++){
            const u=a*2-i*.13
            dot(40+33*Math.cos(u),40+32*Math.sin(u),1.6-i*.07,white)
        }
        c.translate(x,y);c.rotate(a*2+Math.PI/2)
        glow([-6,0,7,0],white,3)
        glow([-3,-7,2,0,-3,7],gold,2.4)
        glow([-6,-3,-5,0,-6,3],white,1.5)
    } else if(k==="dini"){
        for(let i=0;i<7;i++){
            const u=-.25-i*.44
            star(...orbit(u,33),3+2*Math.sin(2*a+i),i%2?white:gold)
        }
        const y=11+3*Math.sin(a)
        c.beginPath();c.arc(40,y,8,-.4,4.2);c.quadraticCurveTo(32,y+4,47,y-3)
        c.closePath();c.fillStyle=gold;c.fill();c.strokeStyle=ink;c.lineWidth=1;c.stroke()
    } else {
        const letters=k==="persian"?"پچژگ":"ضصعق"
        c.font="bold 12px 'Noto Sans Arabic'";c.textAlign="center"
        for(let i=0;i<4;i++){
            const u=(t+i/4)%1,x=40+31*Math.cos(Math.PI*u),y=45-34*Math.sin(Math.PI*u)
            dot(x,y,8.5,white)
            c.fillStyle=k==="persian"?"#a51d51":"#2549aa";c.fillText(letters[i],x,y+2)
        }
    }
    c.restore()
}

// Only inspect the active window. Never treat a browser tab mentioning an editor as coding.
function codingWindow(w) {
    if (!w) return false
    const id = (w.appId || "").toLowerCase()
    if (/(^|[.\-_])(kitty|neovim|nvim|neovide|nvim-qt|goneovim|code|code-oss|code-insiders|vscodium|codium|cursor|zed)$/.test(id)) return true
    if (/^jetbrains-/.test(id)) return true
    return /(?:ghostty|alacritty|wezterm|foot|konsole|terminal|xterm)/.test(id)
        && /\b(?:nvim|neovim)\b/i.test(w.title || "")
}

function propMotion(k,t) {
    const a=2*Math.PI*t, b=Math.sin(Math.PI*t)
    const lean = Math.sin(a)
    switch(k) {
    case "geo": return [-13*lean,-6*b,1-.1*b]
    case "phys": return [5*b*Math.sin(a*7),-5*b*b,1-.08*b]
    case "chem": return [9*b*Math.cos(3*a),-2*b,1-.09*b]
    case "discrete math": return [8*b*Math.cos(5*a),-4*b,1-.1*b]
    case "calc": return [10*lean,3*Math.sin(2*a),1-.08*b]
    case "stats": return [3*lean,-6*Math.abs(Math.sin(3*a)),1-.09*b]
    case "persian": return [-8*b*Math.sin(2*a),-2*b,1-.06*b]
    case "arabic": return [8*Math.sin(2*a),-4*b,1-.07*b]
    case "social studies": return [12*b*Math.cos(a),-5*b,1-.14*b]
    case "dini": return [3*lean,-7*b,1-.1*b]
    default: return [0,0,1]
    }
}
