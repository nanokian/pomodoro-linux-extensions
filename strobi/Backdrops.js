.pragma library

// Sky, horizon, linework and highlights for each miniature scene.
var palettes = {
    "chem": ["#082f42","#19796c","#76ead5","#ffdc84"],
    "phys": ["#201949","#493593","#83deff","#ffdb76"],
    "geo": ["#112f54","#215f81","#8ed8eb","#ffd275"],
    "calc": ["#103f3b","#19544b","#9ff6db","#ffe494"],
    "stats": ["#292649","#55417d","#80ece1","#ffa78f"],
    "discrete math": ["#23193d","#503570","#b6acff","#ffe388"],
    "persian": ["#571e3c","#b34e52","#f7b19e","#ffdf89"],
    "arabic": ["#073c50","#196884","#96e2dc","#ffd699"],
    "dini": ["#161e43","#4b467d","#8fbce9","#ffe59a"],
    "social studies": ["#493223","#966738","#ffda94","#bde9dc"]
}
function has(key) { return Object.prototype.hasOwnProperty.call(palettes,key) }

function draw(c,key,phase) {
    c.clearRect(0,0,288,296)
    if(!has(key)) return
    const [sky,horizon,line,accent]=palettes[key]
    const tau=Math.PI*2, a=phase*tau
    const ivory="#fff7db"
    c.save()
    c.scale(2,2)
    c.translate(72,74)
    c.lineCap="round"
    c.lineJoin="round"
    function point(radius,angle){return [radius*Math.cos(angle),radius*Math.sin(angle)]}
    function stroke(points,color,w,fill) {
        c.beginPath()
        c.moveTo(points[0],points[1])
        for(let i=2;i<points.length;i+=2)c.lineTo(points[i],points[i+1])
        if(fill){c.closePath();c.fillStyle=fill;c.fill()}
        if(w){c.lineWidth=w;c.strokeStyle=color;c.stroke()}
    }
    function circle(x,y,r,col,edge,w) {
        c.beginPath();c.arc(x,y,r,0,tau)
        if(col){c.fillStyle=col;c.fill()}
        if(edge){c.lineWidth=w||1;c.strokeStyle=edge;c.stroke()}
    }
    function label(str,x,y,size,color){
        c.font="bold "+size+"px 'DejaVu Sans'"
        c.textAlign="center";c.strokeStyle=sky;c.lineWidth=2
        c.strokeText(str,x,y);c.fillStyle=color;c.fillText(str,x,y)
    }
    function star(x,y,r,col,n){
        const pts=[]
        for(let i=0;i<2*n;i++){
            const p=point(i%2?r*.41:r,Math.PI*i/n)
            pts.push(x+p[0],y+p[1])
        }
        stroke(pts,null,0,col)
    }
    if(key==="phys"){
        for(let i=0;i<3;i++){
            c.save();c.rotate(i*Math.PI/3+.07*Math.sin(a))
            const u=a+i*2.1
            for(let j=1;j<=7;j++){
                circle(60*Math.cos(u-j*.09),29*Math.sin(u-j*.09),2-j*.22,line)
            }
            circle(60*Math.cos(u),29*Math.sin(u),4,accent,ivory)
            c.restore()
        }
        stroke([-1,-61,-10,-49,-2,-49,-5,-40,9,-54,2,-54,6,-61],null,0,accent)
    } else if(key==="chem"){
        for(let i=0;i<8;i++){
            if(i===6) continue
            const p=point(48+10*(i%2),i*tau/8+.09*Math.sin(a))
            const pts=[]
            for(let j=0;j<=6;j++){
                const v=point(10,j*tau/6)
                pts.push(p[0]+v[0],p[1]+v[1])
            }
            stroke(pts,line,1.4)
            circle(p[0]+5,p[1]-8.66,2.7,i%2?accent:ivory)
        }
        for(let i=0;i<8;i++){
            const t=(phase+i/8)%1
            circle((i%2?1:-1)*(45+7*Math.cos(t*tau+i)),48-100*t,1+3*Math.sin(t*Math.PI),null,ivory)
        }
        label("H₂O",0,-48,11,ivory)
    } else if(key==="geo"){
        c.save(); c.rotate(.13*Math.sin(a))
        stroke([0,-58,51,29,-51,29,0,-58],accent,1.8)
        stroke([-51,-29,51,-29,0,58,-51,-29],line,1.3)
        for(let j=0;j<6;j++){
            const p=point(58,Math.PI/6+j*tau/6)
            circle(p[0],p[1],2.7,ivory)
        }
        c.restore()
        stroke([-56,-8,-56,5,-43,5],accent,2)
        stroke([-56,-2,-49,-2,-49,5],ivory,1.3)
    } else if(key==="calc"){
        for(let j=0;j<2;j++){
            const pts=[]
            for(let x=-64;x<=64;x+=2)pts.push(x, (j?1:-1)*43+10*Math.sin(x/12+a+j))
            stroke(pts,j?line:accent,2)
        }
        const x=42*Math.sin(a),y=-43+10*Math.sin(x/12+a),m=10/12*Math.cos(x/12+a)
        stroke([x-15,y-15*m,x+15,y+15*m],ivory,1.5)
        circle(x,y,3.3,accent,sky)
        label("∫",-52,6,17,ivory);label("dx",51,4,10,ivory)
    } else if(key==="stats"){
        const pts=[]
        for(let i=0;i<13;i++){
            const x=-54+i*9
            const y=43-18*Math.cos(a+i*.6)
            stroke([x,63,x,y],i%2?accent:line,6)
            pts.push(x,-23-29*Math.exp(-Math.pow((x-9*Math.sin(a))/29,2)))
        }
        stroke(pts,accent,1.8)
        for(let i=0;i<pts.length;i+=4)circle(pts[i],pts[i+1],2,ivory)
        label("σ",-51,0,13,line)
    } else if(key==="discrete math"){
        const pts=[]
        for(let i=0;i<10;i++)pts.push([(i<5?-1:1)*(44+i%3*8+3*Math.sin(a+i)),(i%5-2)*25])
        for(let i=0;i<10;i++){
            for(const step of [1,2])if(i%5+step<5)stroke(pts[i].concat(pts[i+step]),line,1.2)
            const p=pts[i]
            circle(p[0],p[1],3.7,i%2?line:accent,sky)
            const v=pts[i%5===4?i-1:i+1],t=(phase*10)%1
            if(i===Math.floor(phase*10)%10)circle(p[0]+(v[0]-p[0])*t,p[1]+(v[1]-p[1])*t,3,ivory)
        }
        label("101",0,-48,10,ivory)
    } else if(key==="persian" || key==="arabic"){
        const flowers=key==="persian"
        for(let i=0;i<7;i++){
            const x=[-48,-17,19,51,-54,49,-42][i], y=[-35,-52,-48,-26,4,13,39][i]
            c.save()
            c.translate(x+3*Math.sin(a+i),y+5*Math.cos(a+i))
            c.rotate(.4*Math.sin(a+i))
            if(flowers){
                stroke([0,5,-5,13,0,11,0,5],accent,1,line)
                for(let j=0;j<5;j++){
                    const p=point(4,j*tau/5)
                    circle(p[0],p[1],3.2,i%2?line:"#db6572")
                }
                circle(0,0,2,accent)
            } else {
                star(0,0,i%2?8:11,accent,8)
                star(0,0,6,line,4)
                circle(0,0,2.4,sky)
            }
            c.restore()
        }
    } else if(key==="dini"){
        for(let i=0;i<25;i++){
            const p=point(44+i%6*3,i*2.4)
            star(p[0],p[1],2.4+1.3*Math.sin(i+a),ivory,4)
        }
        circle(0,-51,9,accent)
        circle(4,-54,8,"#20264c")
        for(const x of [-49,49]){
            const y=-14+3*Math.sin(a+x)
            stroke([x,-50,x,y],accent,1)
            stroke([x,y-3,x+6,y+4,x+4,y+15,x,y+19,x-4,y+15,x-6,y+4],accent,1.4,"#bf6d30")
            circle(x,y+8,3.5,ivory)
        }
    } else if(key==="social studies"){
        for(let i=0;i<12;i++){
            const t=(phase+i/12)%1
            circle(-55+t*110,-33-13*Math.sin(t*Math.PI),1.6,line,sky,.7)
        }
        for(let i=0;i<4;i++){
            const p=point(55,i*tau/4)
            label(["E","S","W","N"][i],p[0],p[1]+4,11,ivory)
        }
        c.rotate(a)
        stroke([-4,-44,0,-63,4,-44],ivory,1,"#e55641")
        stroke([-4,44,0,63,4,44],ivory,1,accent)
    }
    c.restore()
}
