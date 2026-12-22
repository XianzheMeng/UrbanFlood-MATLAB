function X=liveWater(X,B)
%LIVEWATER One committed minute of coupledRun. Preserve all cumulative fluxes.
m=B.m;g=X.g;c=B.c;A=m.A;target=X.time+c.frame_s;
time=X.time;h=X.h;v=X.v;on=X.on;total=X.total;peak=X.error;
while time<target
    dt=min(c.dt_s,target-time);
    while true
        rain=rainGrid(X.f,time,time+dt)/1000;rv=A*sum(rain,'all');
        input=rain(:)+m.R*rain(:);input(m.roof)=0;
        available=h+input;infil=min(available,hortonDepth(m.f0,m.fc,c.decay_hr,time,dt));
        [trial,wd]=waveTransfer(available-infil,m,c,dt);
        [hc,v2,switchOn,b]=drainStep(trial(g.cell),v,on,g,dt);trial(g.cell)=hc;
        if wd.C<=c.cflLimit && min(trial)>=0 && wd.error<=c.solveTol_m,break;end
        dt=dt/2;assert(dt>=c.minStep_s,'UI:Step','水动力步长低于允许下限');
    end
    h=trial;v=v2;on=switchOn;time=time+dt;
    total=total+[rv A*sum(infil,'all') dt*wd.out sum(b.x) b.pump sum(b.y) dt*sum(b.q)];
    residual=total(1)-total(2)-total(3)-total(5)-A*sum(h)-sum(v);
    peak=max(peak,abs(residual));
    assert(peak<c.absTol_m3&&min(v)>=0,'UI:Mass','水量不守恒');
end
X.time=time;X.h=h;X.v=v;X.on=on;X.total=total;X.error=peak;X.q=[b.q;b.pump/dt];
end
