// GelLaneQuant 5.1 — MIT. See LICENSE and README.
// Derived from PU9 Gel Quantification V5.1; shared algorithm, localized UI.
macro "GelLaneQuant V5.1 中文版" {
    requires("1.53t");
    if (nImages==0) exit("请先打开原始胶图。");
    originalID=getImageID(); originalName=getTitle();
    if (startsWith(originalName,"GelLaneQuant_Processed") || startsWith(originalName,"PU9_Processed")) exit("请选择原始胶图，而非处理后的副本。");
    getDimensions(imgW,imgH,imgC,imgZ,imgT);
    if (imgC*imgZ*imgT>1) exit("请使用单张二维图像。");
    // Parameters before non-modal selection dialogs; avoids one suspected focus transition.
    Dialog.create("GelLaneQuant V5.1 参数");
    Dialog.addNumber("泳道总数（包含中间Marker）",12);
    Dialog.addNumber("背景扣除半径（像素）",250);
    Dialog.addNumber("泳道边界搜索范围（%）",30);
    Dialog.addNumber("横向平滑半径（像素）",8);
    Dialog.addNumber("纵向平滑半径（像素）",5);
    Dialog.addNumber("目标条带边界阈值（%）",5);
    Dialog.addNumber("连续低信号像素行数",6);
    Dialog.addNumber("条带边缘额外扩展（像素）",3);
    Dialog.addCheckbox("浅色背景、深色条带",true);
    Dialog.addCheckbox("保留之前的分析结果",true);
    Dialog.addString("样品名称（英文逗号分隔，Marker填M）","",35);
    Dialog.addString("总蛋白浓度 mg/mL（可选，英文逗号分隔）","",35);
    Dialog.addNumber("反应总体积（μL）",500);
    Dialog.addNumber("目标蛋白终浓度（mg/mL）",0.2);
    Dialog.show();
    lanes=floor(Dialog.getNumber()); radius=Dialog.getNumber();
    laneSearch=Dialog.getNumber()/100; sx=floor(Dialog.getNumber()); sy=floor(Dialog.getNumber());
    threshold=Dialog.getNumber()/100; consecutive=floor(Dialog.getNumber()); padding=floor(Dialog.getNumber());
    darkBands=Dialog.getCheckbox(); appendResults=Dialog.getCheckbox();
    sampleText=Dialog.getString(); bcaText=Dialog.getString();
    reactionVolume=Dialog.getNumber(); targetConc=Dialog.getNumber();
    if (lanes<1 || radius<=0 || laneSearch<=0 || laneSearch>=0.5 || sx<0 || sy<0 || threshold<=0 || threshold>=1 || consecutive<1 || padding<0 || reactionVolume<=0 || targetConc<=0) exit("参数设置错误。");
    names=split(sampleText,","); bcaValues=split(bcaText,",");
    if (lengthOf(sampleText)>0 && names.length!=lanes) exit("样品名称数量必须等于原始泳道数量。");
    if (lengthOf(bcaText)>0 && bcaValues.length!=lanes) exit("浓度数量必须等于原始泳道数量，Marker可填0。");
    sampleNames=newArray(lanes);
    for(i=0;i<lanes;i++) {
        sampleNames[i]="样品_"+(i+1);
        if(lengthOf(sampleText)>0) sampleNames[i]=names[i];
    }
    if(roiManager("count")>0) {
        Dialog.create("已有ROI选区"); Dialog.addCheckbox("请先保存旧ROI。是否允许清空ROI Manager？",false); Dialog.show();
        if(!Dialog.getCheckbox()) exit("已取消，旧ROI保留。");
    }
    selectImage(originalID); run("Select None"); setTool("rectangle");
    waitForUser("第一步：框选全部泳道","框选全部待测泳道，可包含中间Marker。排除文字和大片空白。完成后点击OK。");
    if(getImageID()!=originalID || selectionType()!=0) exit("请在正确的图片上使用矩形选区。");
    getSelectionBounds(gx,gy,gw,gh);
    run("Select None");
    waitForUser("第二步：框选目标蛋白区域","框选目标蛋白所在的横向区域，覆盖最粗条带的完整高度，尽量排除相邻杂蛋白。点击OK。");
    if(getImageID()!=originalID || selectionType()!=0) exit("请在正确的图片上使用矩形选区。");
    getSelectionBounds(tx,ty,tw,th);
    if(gw<lanes*2 || gh<2 || th<2 || ty<gy || ty+th>gy+gh) exit("选区尺寸或目标区域高度不正确。");
    run("Select None");
    run("Duplicate...","title=GelLaneQuant_Processed_V5.1"); processedID=getImageID();
    if(bitDepth==24) run("8-bit");
    run("32-bit");
    if(darkBands) { run("Subtract Background...","rolling="+radius+" light"); run("Multiply...","value=-1"); }
    else run("Subtract Background...","rolling="+radius);
    run("Min...","value=0"); resetMinAndMax(); run("Select None"); Overlay.clear;
    horizontal=newArray(gw);
    for(i=0;i<gw;i++) { sum=0; for(j=0;j<gh;j++) sum+=maxOf(0,getPixel(gx+i,gy+j)); horizontal[i]=sum; }
    smoothX=smoothProfile(horizontal,sx);
    boundaries=newArray(lanes+1); boundaries[0]=0; boundaries[lanes]=gw; pitch=gw/lanes;
    for(i=1;i<lanes;i++) {
        expected=round(i*pitch); a=maxOf(1,expected-round(pitch*laneSearch)); b=minOf(gw-1,expected+round(pitch*laneSearch));
        best=expected; minValue=1e30;
        for(j=a;j<=b;j++) { score=smoothX[j]*(1+0.25*abs(j-expected)/pitch); if(score<minValue) { minValue=score; best=j; } }
        boundaries[i]=maxOf(boundaries[i-1]+1,minOf(gw-(lanes-i),best));
    }
    laneX=newArray(lanes); laneY=newArray(lanes); laneW=newArray(lanes); laneH=newArray(lanes);
    bandX=newArray(lanes); bandY=newArray(lanes); bandW=newArray(lanes); bandH=newArray(lanes);
    laneNames=newArray(lanes); bandNames=newArray(lanes); active=newArray(lanes);
    for(i=0;i<lanes;i++) {
        lx=gx+boundaries[i]; ly=gy; lw=boundaries[i+1]-boundaries[i]; lh=gh;
        laneX[i]=lx; laneY[i]=ly; laneW[i]=lw; laneH[i]=lh;
        laneNames[i]="L_"+(i+1)+"_"+sampleNames[i]; bandNames[i]="B_"+(i+1)+"_"+sampleNames[i];
        profile=newArray(lh);
        for(j=0;j<lh;j++) { sum=0; for(k=0;k<lw;k++) sum+=maxOf(0,getPixel(lx+k,ly+j)); profile[j]=sum; }
        smoothY=smoothProfile(profile,sy); searchStart=ty-ly; searchEnd=ty+th-ly-1;
        peak=searchStart; peakValue=smoothY[peak]; baseline=peakValue;
        for(j=searchStart;j<=searchEnd;j++) { if(smoothY[j]>peakValue) {peakValue=smoothY[j]; peak=j;} baseline=minOf(baseline,smoothY[j]); }
        cutoff=baseline+(peakValue-baseline)*threshold; upper=searchStart; lower=searchEnd; lowCount=0;
        for(j=peak;j>=searchStart;j--) { if(smoothY[j]<=cutoff) lowCount++; else lowCount=0; if(lowCount>=consecutive) {upper=j+consecutive; break;} }
        lowCount=0;
        for(j=peak;j<=searchEnd;j++) { if(smoothY[j]<=cutoff) lowCount++; else lowCount=0; if(lowCount>=consecutive) {lower=j-consecutive; break;} }
        upper=minOf(peak,maxOf(searchStart,upper-padding)); lower=maxOf(peak,minOf(searchEnd,lower+padding));
        bandX[i]=lx; bandY[i]=ly+upper; bandW[i]=lw; bandH[i]=lower-upper+1;
        showProgress(i+1,lanes);
    }
    roiManager("reset");
    for(i=0;i<lanes;i++) addNamed(laneX[i],laneY[i],laneW[i],laneH[i],laneNames[i],"blue",1.5);
    for(i=0;i<lanes;i++) addNamed(bandX[i],bandY[i],bandW[i],bandH[i],bandNames[i],"green",2);
    roiManager("deselect"); run("Select None"); roiManager("show all without labels"); setTool("rectangle");
    validAll=false;
    while(!validAll) {
        waitForUser("第三步：自由调整或删除选区","蓝色L_为完整泳道，绿色B_为目的条带。请在ROI Manager选择条目，调整矩形后点击Update保存。删除任意一个配对框即可排除该泳道（如Marker）。不要重命名或新增ROI。全部修改保存后点击OK。");
        selectImage(processedID); validAll=true; errorText=""; validCount=0; skippedCount=0; previous=-1;
        for(i=0;i<lanes;i++) {
            active[i]=0;
            li=RoiManager.getIndex(laneNames[i]); bi=RoiManager.getIndex(bandNames[i]);
            if(li<0 || bi<0) skippedCount++;
            else {
                roiManager("select",li); laneType=selectionType(); getSelectionBounds(lx,ly,lw,lh);
                roiManager("select",bi); bandType=selectionType(); getSelectionBounds(bx,by,bw,bh);
                if(laneType!=0 || bandType!=0 || lw<1 || lh<1 || bw<1 || bh<1 || lx<0 || ly<0 || lx+lw>imgW || ly+lh>imgH || bx<lx || by<ly || bx+bw>lx+lw || by+bh>ly+lh || bh>lh*0.5) {
                    validAll=false; errorText+=sampleNames[i]+": "+"矩形无效或目标条带超出泳道"+"\n";
                } else {
                    laneX[i]=lx; laneY[i]=ly; laneW[i]=lw; laneH[i]=lh;
                    bandX[i]=bx; bandY[i]=by; bandW[i]=bw; bandH[i]=bh;
                    active[i]=1; validCount++;
                    if(previous>=0) { if(lx<laneX[previous]+laneW[previous]) {validAll=false; errorText+=sampleNames[previous]+" / "+sampleNames[i]+": "+"泳道重叠或顺序错误"+"\n";} }
                    previous=i;
                }
            }
        }
        if(validCount==0) {validAll=false; errorText+="没有剩余有效配对。";}
        roiManager("deselect"); run("Select None"); roiManager("show all without labels");
        if(!validAll) showMessage("选区需要调整",errorText+"\n"+"请调整所列选区并点击Update，或删除不需要的配对。其他修改保留。");
    }
    // Delete orphan entries only after validation. Lookup again after each deletion.
    for(i=0;i<lanes;i++) if(active[i]==0) {
        li=RoiManager.getIndex(laneNames[i]); if(li>=0) {roiManager("select",li); roiManager("delete");}
        bi=RoiManager.getIndex(bandNames[i]); if(bi>=0) {roiManager("select",bi); roiManager("delete");}
    }
    selectImage(processedID); run("Select None");
    if(!appendResults) run("Clear Results");
    startRow=nResults; resultCount=0;
    for(i=0;i<lanes;i++) if(active[i]==1) {
        row=startRow+resultCount;
        total=integrateROI(laneX[i],laneY[i],laneW[i],laneH[i]); target=integrateROI(bandX[i],bandY[i],bandW[i],bandH[i]);
        fraction=NaN; percent=NaN; status="几何检查通过；需核查条带身份及线性";
        if(total>0 && target>=0 && target<=total) {fraction=target/total; percent=100*fraction;} else status="积分异常";
        setResult("Image",row,originalName); setResult("Sample",row,sampleNames[i]); setResult("Original_Lane",row,i+1);
        setResult("Target_Percent",row,percent); setResult("Percentage",row,d2s(percent,2)+"%");
        setResult("Total_IntDen",row,total); setResult("Target_IntDen",row,target);
        setResult("Lane_X",row,laneX[i]); setResult("Lane_Y",row,laneY[i]); setResult("Lane_W",row,laneW[i]); setResult("Lane_H",row,laneH[i]);
        setResult("Band_X",row,bandX[i]); setResult("Band_Y",row,bandY[i]); setResult("Band_W",row,bandW[i]); setResult("Band_H",row,bandH[i]);
        if(lengthOf(bcaText)>0) {
            bca=parseFloat(bcaValues[i]);
            if(!isNaN(bca) && bca>0 && !isNaN(fraction)) {
                conc=bca*fraction; setResult("Total_Protein_mg_mL",row,bca); setResult("Estimated_Target_mg_mL",row,conc);
                if(conc>0) {vol=reactionVolume*targetConc/conc; setResult("Lysate_uL",row,vol); if(vol>reactionVolume) status+="; "+"浓度不足";}
            }
        }
        setResult("QC",row,status); resultCount++; showProgress(resultCount,validCount);
    }
    // Preserve final ROI coordinates and restore colors.
    for(i=0;i<lanes;i++) if(active[i]==1) {
        roiManager("select",RoiManager.getIndex(laneNames[i])); Roi.setStrokeColor("blue"); Roi.setStrokeWidth(1.5); roiManager("update");
        roiManager("select",RoiManager.getIndex(bandNames[i])); Roi.setStrokeColor("green"); Roi.setStrokeWidth(2); roiManager("update");
    }
    roiManager("deselect"); run("Select None"); roiManager("show all without labels"); updateResults();
    showMessage("分析完成","有效样品 / 跳过泳道 / 累计结果："+resultCount+" / "+skippedCount+" / "+nResults+"\n\n"+"请将Results保存为CSV，ROI Manager选区保存为ZIP。");
}
function addNamed(x,y,w,h,name,color,width) {
    makeRectangle(x,y,w,h); Roi.setStrokeColor(color); Roi.setStrokeWidth(width);
    roiManager("add"); roiManager("select",roiManager("count")-1); roiManager("rename",name);
}
function integrateROI(x,y,w,h) {
    total=0;
    for(iy=y;iy<y+h;iy++) for(ix=x;ix<x+w;ix++) total+=maxOf(0,getPixel(ix,iy));
    return total;
}
function smoothProfile(input,radius) {
    n=input.length; output=newArray(n);
    for(p=0;p<n;p++) {s=0; count=0; a=maxOf(0,p-radius); b=minOf(n-1,p+radius); for(q=a;q<=b;q++) {s+=input[q]; count++;} output[p]=s/count;}
    return output;
}
