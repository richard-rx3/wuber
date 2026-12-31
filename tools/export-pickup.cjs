// SPDX-License-Identifier: GPL-3.0-only
// Offline, one-time art export. No HTML, JavaScript, web requests or render
// dependencies enter the addon. Run with Node + @napi-rs/canvas 0.1.100 and the original
// Wuber-RX3-Pickup-Prototype.html, from any directory.
// Usage: node tools/export-pickup.cjs ./Wuber-RX3-Pickup-Prototype.html [proof.png]
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const { createHash } = require('node:crypto');
const { createCanvas,loadImage } = require('@napi-rs/canvas');
const vm=require('node:vm');
const root = path.join(__dirname, '..', 'Wuber');
const out = path.join(root, 'Media', 'Pickup');
const digest = '457af87387f7062bd15c391f7764a58f0299172503439401913834863d0f13bd';
if (!process.argv[2]) throw Error('Pass the original pickup prototype HTML file');
const html = fs.readFileSync(process.argv[2], 'utf8').replace(/\r\n/g, '\n');
if (createHash('sha256').update(html).digest('hex') !== digest)
    throw Error('Unrecognized prototype. Review any changes before exporting.');
function part(a,b) {
    const i=html.indexOf(a), j=html.indexOf(b,i+1);
    if(i<0 || j<0) throw Error('Missing section '+a);
    return html.slice(i,j);
}
const definitions=part('const SIN =','/* ============ APP:') +
    '\nconst W=360,H=300,END=24;\n' + part('const TOPI =','function view()');
const fx=part('const h1 = T >= 20.8','if (v.warp > 0');
const warp=part('if (v.warp > 0','\n}\n');
const pin=part('const pin = (c, strong)','if (v.mode');
const defs=part('<defs>','</defs>')+'</defs>';

// Runs in an offline isolated canvas context with the drawing functions above.
async function render() {
    const cv=(w,h=w)=>createCanvas(w,h);
    const ctx=c=>c.getContext('2d',{willReadFrequently:true});
    buildGround();
    const P={};
    const terrain=cv(1024);
    const mg=ctx(terrain);
    mg.imageSmoothingQuality='high';
    mg.drawImage(paintMap(2.5),0,0,1024,1024);
    const images={map:terrain};
    const frames=[];
    const side=1024;
    // Capture only occupied pixels with an extra transparent border. Offsets
    // stay relative to the exact subpixel anchor for camera interpolation.
    function frame(key,anchor,scale,paint,opts={}) {
        const size=opts.size||384, c=cv(size), g=ctx(c);
        const [x,y]=anchor, center=size/2;
        g.setTransform(scale,0,0,scale,center-x*scale,center-y*scale);
        g.lineCap='round'; g.lineJoin='round';
        paint(g);
        const data=g.getImageData(0,0,size,size).data;
        let l=size,r=-1,t=size,b=-1;
        for(let j=0;j<size;j++) for(let i=0;i<size;i++) {
            if(!data[4*(j*size+i)+3]) continue;
            l=Math.min(l,i); t=Math.min(t,j); r=Math.max(r,i); b=Math.max(b,j);
        }
        if(r<0) {
            if(!['warp0','warp20','iron-effect-17.5','khar-effect-17.5'].includes(key)) throw Error('Empty frame '+key);
            l=r=t=b=center;
        }
        if(opts.fixed) {
            [l,t,r,b]=opts.fixed; r--; b--;
        } else {
            if (Math.min(l,t,size-1-r,size-1-b)<2) throw Error('clipped '+key);
            l--;t--;r++;b++;
        }
        const w=r-l+1,h=b-t+1;
        const desc=[null,(l-center)/scale,(t-center)/scale,w/scale,h/scale];
        const pixels=g.getImageData(l,t,w,h);
        frames.push({key,desc,pixels,w:w+4,h:h+4});
        return desc;
    }
    for (const rt of ['iron','khar']) {
        const r=ROUTES[rt], sp=SPOT[rt];
        const p=P[rt]={gate:proj(...r.end), ring:proj(...sp.ring), a:proj(...sp.a), b:proj(...sp.b),
            path:[],samples:[],drake:[],fx:[]};
        for(let i=0;i<=100;i++) p.path.push(proj(...at(r,r.L*i/100)));
        for(let i=0;i<=240;i++){
            const t=i/10, k=along(t), loc=proj(...at(r,k*r.L)), cam=camAt(rt,t);
            p.samples.push([...loc,cam.x,cam.y,cam.z,k]);
            // Keep the folded pose still after touchdown.
            if(i<=204) {
                const sprite=pose(r,t,rt==='iron'?'ember':'ashveil',false);
                p.drake.push(frame(rt+i,loc,clamp(cam.z*0.818,0.795,1.22),g=>drake(g,sprite)));
            } else p.drake.push(p.drake[204]);
        }
        const portal=(t,arrived)=>frame(rt+'-effect-'+t,p.ring,1.51,
           g=>renderFX(g,sp,t,{still:false, gone:true,closed:arrived,you:arrived}));
        for(let i=175;i<=240;i++) p.fx.push(portal(i/10,false));
        p.arrived=portal(24,true);
    }
    P.walk=curve(ROAD.map(p=>[...p,0]),10).map(([x,y])=>proj(x,y,ground(x,y)));
    const origin=proj(...IRON);
    P.pin=frame('pin',origin,3,g=>renderPin(g,true));
    P.pinDim=frame('pinDim',origin,3,g=>renderPin(g,false));
    P.ring=frame('ring',[0,0],3,g=>{
        g.beginPath(); g.ellipse(0,0,11,8.8,0,0,Math.PI*2);
        g.strokeStyle='rgb('+LIME+')'; g.lineWidth=1.4; g.stroke();
    });
    P.you=frame('you',origin,3,g=>person(g,...IRON,1.15,true,true));
    // Rasterize the two vector wordmarks directly from the handoff.
    for (const [id,w,h,box] of [['rx',50,22,'0 0 150 66'],['wu',200,49,'12 0 380 94']]) {
        const shapes=svgDefs.slice(svgDefs.indexOf('<g id="'+id+'"'),id==='rx'?svgDefs.indexOf('<g id="wu"'):svgDefs.indexOf('</defs>'));
        const source='<svg xmlns="http://www.w3.org/2000/svg" width="'+w*2+'" height="'+h*2+'" viewBox="'+box+'" fill="#fff">'+shapes+'</svg>';
        const icon=await loadIcon(source);
        const dim=w*2;
        const entry=frame(id,[0,0],2,g=>g.drawImage(icon,-w/2,-h/2,w,h),
            {size:dim,fixed:[0,w-h,dim,w+h]});
        entry[1]=0; entry[2]=0; P[id]=entry;
    }
    const sp=SPOT.iron;
    const wp=proj(sp.ring[0],sp.ring[1],sp.ring[2]+45);
    P.warp=[];
    for(let i=0;i<=20;i++) {
        P.warp.push(frame('warp'+i,wp,0.34,g=>renderWarp(g,sp,{warp:i/20},360,300,1),
            {size:178,fixed:(i===0||i===20)?[88,88,90,90]:[0,0,178,178]}));
    }

    // Best-fit rows: two clear pixels around every rectangle isolate adjacent
    // poses, including premultiplied antialias pixels on the wing membrane.
    frames.sort((a,b)=>b.h-a.h || b.w-a.w);
    const pages=[];
    for(const f of frames) {
        let row, remaining=Infinity;
        for(const page of pages) for(const s of page.rows) {
            const spare=side-s.x-f.w;
            if(spare>=0 && spare<remaining) { row=s; remaining=spare; }
        }
        if(!row) {
            let page=pages.find(p=>p.used+f.h<=side);
            if(!page) {
                const name='sheet'+(pages.length+1);
                images[name]=cv(side);
                page={name,rows:[],used:0,g:ctx(images[name])};
                pages.push(page);
            }
            row={x:0,y:page.used,page};
            page.rows.push(row);
            page.used+=f.h;
        }
        const x=row.x+2,y=row.y+2;
        row.page.g.putImageData(f.pixels,x,y);
        row.x+=f.w;
        f.desc[0]=row.page.name;
        f.desc.push(x/side,(x+f.w-4)/side,y/side,(y+f.h-4)/side);
    }
    // Keep the last partial sheet a power of two, but avoid empty rows.
    for (const page of pages) {
        const h=Math.pow(2,Math.ceil(Math.log2(page.used)));
        if(h===side) continue;
        const small=cv(side,h);
        ctx(small).drawImage(images[page.name],0,0);
        images[page.name]=small;
        for(const f of frames) if(f.desc[0]===page.name) {
            f.desc[7]*=side/h;
            f.desc[8]*=side/h;
        }
    }
    const proof=cv(360*4,300*4), pg=ctx(proof);
    function previewSprite(d,p,z) {
        const [sheet,x,y,w,h,l,r,t,b]=d, s=images[sheet];
        pg.drawImage(s,l*s.width,t*s.height,(r-l)*s.width,(b-t)*s.height,p[0]+x,p[1]+y,w,h);
    }
    let i=0;
    for(const rt of ['iron','khar']) for(const n of [0,50,97,155,187,209,227,240]) {
        const p=P[rt], [x,y,cx,cy,z]=p.samples[n];
        const l=i%4*360, t=Math.floor(i/4)*300;
        pg.save(); pg.translate(l,t); pg.beginPath(); pg.rect(0,0,360,300); pg.clip();
        pg.translate(180,150); pg.scale(z,z); pg.translate(-cx,-cy);
        pg.drawImage(images.map,0,0,WW,MAPH);
        previewSprite(p.drake[n],[x,y],z);
        if(n>=175) previewSprite(p.fx[n-175],p.ring,z);
        else previewSprite(P.pin,p.ring,z);
        pg.restore(); i++;
    }
    pg.translate(8,8); previewSprite(P.rx,[0,0]); previewSprite(P.wu,[100,0]);
    globalThis.buffers=images;
    return {P,proof:proof.toDataURL(),names:Object.keys(images),used:pages.map(t=>t.used)};
}

async function main(){
    {
        const src='const Math=globalThis.Math;'+definitions+
            '\nfunction renderFX(g,sp,T,v){const ringP=proj(...sp.ring);'+fx+'}\n'+
            'function renderWarp(g,sp,v,w,h,z){'+warp+'}\n'+
            'function renderPin(g,strong){'+pin+'pin(IRON,strong);}\n'+
            'const svgDefs='+JSON.stringify(defs)+';\n'+
            'globalThis.exportArt='+render.toString()+';';
        const ctx=vm.createContext({Math,createCanvas,loadIcon:s=>loadImage(Buffer.from(s)),
            document:{createElement:()=>createCanvas(1,1)}},{codeGeneration:{strings:false,wasm:false}});
        vm.runInContext(src,ctx);
        const {P,proof,names,used}=await ctx.exportArt();
        if(process.argv[3]) fs.writeFileSync(process.argv[3],Buffer.from(proof.split(',')[1],'base64'));
        console.log('Packing rows',used);
        fs.mkdirSync(out,{recursive:true});
        for(const name of names) {
            const c=ctx.buffers[name], w=c.width, h=c.height;
            const bytes=c.getContext('2d').getImageData(0,0,w,h).data;
            // Uncompressed BGRA texture with bottom-left origin and 8 bits of alpha.
            const tga=Buffer.alloc(18+w*h*4);
            tga[2]=2; tga.writeUInt16LE(w,12); tga.writeUInt16LE(h,14); tga[16]=32; tga[17]=8;
            for(let y=0;y<h;y++) for(let x=0;x<w;x++) {
                const src=(y*w+x)*4, dst=18+((h-1-y)*w+x)*4;
                tga[dst]=bytes[src+2]; tga[dst+1]=bytes[src+1]; tga[dst+2]=bytes[src]; tga[dst+3]=bytes[src+3];
            }
            fs.writeFileSync(path.join(out,name+'.tga'),tga);
            console.log(name,w,h);
        }
        const serialize=v=>{
            if(Array.isArray(v)) return '{'+v.map(serialize).join(',')+'}';
            if(typeof v==='string') return JSON.stringify(v);
            if(!Number.isFinite(v)) throw Error('Invalid atlas metadata');
            return Number(v.toFixed(7)).toString();
        };
        const lines=[
            '-- SPDX-License-Identifier: GPL-3.0-only',
            '-- Generated by tools/export-pickup.cjs from the supplied practice prototype.',
            '-- All geometry is fictional. Samples are {pathX, pathY, camX, camY, zoom, distanceRatio}.',
            '-- Atlas entries are {sheet, dx, dy, width, height, u0, u1, v0, v1}.',
            'local _, W = ...','local P = W.Module("RX3.PickupData", {})','W.PickupData = P'
        ];
        function add(key,v) {
            if(Array.isArray(v) && Array.isArray(v[0])) {
                lines.push(key+' = {');
                for(let i=0;i<v.length;i+=2)
                    lines.push('    '+v.slice(i,i+2).map(serialize).join(',')+',');
                lines.push('}');
            } else if(Array.isArray(v)) lines.push(key+' = '+serialize(v));
            else { lines.push(key+' = {}'); for(const [k,x] of Object.entries(v)) add(key+'.'+k,x); }
        }
        for(const [k,x] of Object.entries(P)) add('P.'+k,x);
        fs.writeFileSync(path.join(root,'RX3','PickupData.lua'),lines.join('\n')+'\n');
    }
}
main().catch(e=>{console.error(e);process.exitCode=1;});
