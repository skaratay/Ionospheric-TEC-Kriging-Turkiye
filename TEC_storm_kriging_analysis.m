%% ============================================================
%  TEC_storm_analysis_FINAL10.m
%
%  Fixes vs FINAL9:
%    - Correct TUSAGA station coordinates (from official PDF)
%    - Fig3c/3d: "data1" removed from legend
%    - Fig6: equal-size panels via subplot
%    - xline HandleVisibility off
%% ============================================================
clear; clc; close all;

%% ============================================================
%  0. SETTINGS
%% ============================================================
TEC_ALL_FILE   = 'TEC_ALL.xlsx';
TEC_QUIET_FILE = 'TEC_quiet.xlsx';
QUIET_SHEET    = '07May2022';

DT_MIN          = 2.5;
SAMPLES_PER_DAY = round(24*60/DT_MIN);
AVG_WINDOW      = round(60/DT_MIN);
N_HOURS         = 24;
Z_DETECT        = 2.0;

MAP_LAT = [35 42.5];
MAP_LON = [25 45];

GRID_F = 0.1;  % 0.2'den artırıldı, makul hız/kalite dengesi
[lon_f,lat_f] = meshgrid(25.0:GRID_F:45.0, 35.0:GRID_F:42.5);

FIG_DIR = 'figures_TSP';
if ~exist(FIG_DIR,'dir'), mkdir(FIG_DIR); end

set(0,'DefaultAxesFontName','Times New Roman');
set(0,'DefaultTextFontName','Times New Roman');
set(0,'DefaultAxesFontSize',8);

CMAP_BWR = div_bwr_cmap(512);
CMAP_HOT = hot_r_cmap(256);
CMAP_PAR = parula(256);

%% ============================================================
%  1. STATION COORDINATES  (corrected from TUSAGA official PDF)
%% ============================================================
station_data = {
    'AKLE', 36.71, 38.94;
    'ANTL', 36.88, 30.66;
    'APK1', 39.04, 38.48;
    'ARTV', 41.17, 41.81;
    'BIN1', 38.88, 40.50;
    'CES1', 38.32, 26.44;
    'DEI1', 39.03, 28.64;
    'EDIR', 41.40, 26.33;
    'EMR2', 39.02, 31.15;
    'GEM1', 39.18, 36.08;
    'GIRS', 40.92, 38.38;
    'HAT2', 36.20, 36.15;
    'INE3', 41.97, 33.45;
    'ISTN', 41.17, 29.09;
    'IZMT', 41.04, 30.85;
    'KIS1', 39.16, 34.15;
    'MUG1', 37.12, 28.21;
    'MUR1', 38.59, 43.45;
    'NSY1', 37.07, 41.21;
    'SAM1', 41.30, 36.33;
    'SILF', 36.38, 33.93;
    'SEM1', 37.18, 44.34;
};
station_ids  = station_data(:,1);
station_lats = cell2mat(station_data(:,2));
station_lons = cell2mat(station_data(:,3));
N_ST         = size(station_data,1);

%% ============================================================
%  2. STORM METADATA
%% ============================================================
storm_meta = {
    '14May2019', 6.3, 'G2', 'Spring';
    '12May2021', 7.0, 'G3', 'Spring';
    '12Oct2021', 6.3, 'G2', 'Autumn';
    '03Nov2021', 6.3, 'G2', 'Autumn';
    '04Nov2021', 7.7, 'G3', 'Autumn';
    '13Mar2022', 6.3, 'G2', 'Spring';
    '10Apr2022', 6.6, 'G2', 'Spring';
    '17Aug2022', 6.6, 'G2', 'Summer';
    '04Sep2022', 6.3, 'G2', 'Summer';
    '27Feb2023', 6.6, 'G2', 'Winter';
    '23Mar2023', 7.0, 'G3', 'Spring';
    '24Mar2023', 8.0, 'G4', 'Spring';
    '23Apr2023', 8.3, 'G4', 'Spring';
    '24Apr2023', 8.0, 'G4', 'Spring';
};
storm_ids    = storm_meta(:,1);
storm_kp     = cell2mat(storm_meta(:,2));
storm_class  = storm_meta(:,3);
storm_season = storm_meta(:,4);
N_STORMS     = size(storm_meta,1);

idx_G2 = find(storm_kp < 7.0);
idx_G3 = find(storm_kp >= 7.0 & storm_kp < 8.0);
idx_G4 = find(storm_kp >= 8.0);
cl_groups = {idx_G2, idx_G3, idx_G4};
cl_colors = {[0.20 0.45 0.85],[0.95 0.50 0.05],[0.80 0.08 0.08]};
cl_labels = {'G2 (K_p 6.3–6.6)','G3 (K_p 7.0–7.7)','G4 (K_p 8.0–8.3)'};

%% ============================================================
%  3. LOAD DATA
%% ============================================================
fprintf('=== Loading TEC data ===\n');
TEC_storm = NaN(SAMPLES_PER_DAY,N_STORMS,N_ST);
for s = 1:N_ST
    sid = station_ids{s};
    try
        raw = readmatrix(TEC_ALL_FILE,'Sheet',sid,'NumHeaderLines',1);
        nr = min(size(raw,1),SAMPLES_PER_DAY);
        nc = min(size(raw,2),N_STORMS);
        TEC_storm(1:nr,1:nc,s) = raw(1:nr,1:nc);
        fprintf('  OK: %s\n',sid);
    catch ME
        warning('  FAILED: %s — %s',sid,ME.message);
    end
end
raw_q = readmatrix(TEC_QUIET_FILE,'Sheet',QUIET_SHEET,'NumHeaderLines',1);
TEC_quiet = NaN(SAMPLES_PER_DAY,N_ST);
TEC_quiet(1:min(size(raw_q,1),SAMPLES_PER_DAY), ...
          1:min(size(raw_q,2),N_ST)) = ...
    raw_q(1:min(size(raw_q,1),SAMPLES_PER_DAY), ...
          1:min(size(raw_q,2),N_ST));
fprintf('  OK: quiet day\n\n');

%% ============================================================
%  4. HOURLY AVERAGING
%% ============================================================
TEC_h_storm = NaN(N_HOURS,N_STORMS,N_ST);
TEC_h_quiet = NaN(N_HOURS,N_ST);
for h = 1:N_HOURS
    idx = (h-1)*AVG_WINDOW+(1:AVG_WINDOW);
    idx = idx(idx<=SAMPLES_PER_DAY);
    for s = 1:N_ST
        TEC_h_quiet(h,s) = nanmean(TEC_quiet(idx,s));
        for d = 1:N_STORMS
            TEC_h_storm(h,d,s) = nanmean(TEC_storm(idx,d,s));
        end
    end
end

%% ============================================================
%  5. ΔTEC AND Z-SCORE
%% ============================================================
TEC_h_quiet_3d = reshape(TEC_h_quiet,[N_HOURS,1,N_ST]);
% Eşik: quiet TEC < 1 TECU ise NaN yap (bölme hatasını önle)
TEC_h_quiet_3d(TEC_h_quiet_3d < 1) = NaN;
dTEC    = (TEC_h_storm-TEC_h_quiet_3d)./TEC_h_quiet_3d*100;
mu_q    = reshape(nanmean(TEC_h_quiet,1),[1 1 N_ST]);
sig_q   = reshape(nanstd(TEC_h_quiet,0,1),[1 1 N_ST]);
sig_q(sig_q<0.01) = 0.01;
z_score = (TEC_h_storm-mu_q)./sig_q;

peak_dTEC = NaN(N_ST,N_STORMS);
peak_z    = NaN(N_ST,N_STORMS);
for s = 1:N_ST
    for d = 1:N_STORMS
        ts = dTEC(:,d,s);
        [mx,~]=max(ts); [mn,~]=min(ts);
        if abs(mx)>=abs(mn), peak_dTEC(s,d)=mx;
        else,                peak_dTEC(s,d)=mn; end
        peak_z(s,d) = max(abs(z_score(:,d,s)));
    end
end
fprintf('ΔTEC and z-score done.\n\n');

%% ============================================================
%  6. LAND + GRIDS
%% ============================================================
land = shaperead('landareas.shp','UseGeoCoords',true);

%% ============================================================
%  FIGURE 3: Z-SCORE DETECTION (2x2)
%% ============================================================
fprintf('Generating Fig3...\n');

detect_count  = sum(peak_z>Z_DETECT,2);
mean_peak_z   = nanmean(peak_z,2);
storm_det_cnt = sum(peak_z>Z_DETECT,1)';

Z_cnt = ordinary_krig(station_lons,station_lats,double(detect_count), ...
                      lon_f,lat_f,0,14);
Z_mz  = ordinary_krig(station_lons,station_lats,mean_peak_z, ...
                      lon_f,lat_f,1,6);

fig3 = figure('Units','inches','Position',[0.5 0.5 10.0 8.5], ...
              'Color','w','Name','Fig3_ZScore_Detection');

% ---- 3a ----
axes('Position',[0.04 0.50 0.42 0.42]);
axesm('MapProjection','lambert','MapLatLimit',MAP_LAT,'MapLonLimit',MAP_LON, ...
      'Frame','on','Grid','on', ...
      'MeridianLabel','on','ParallelLabel','on', ...
      'MLabelParallel','south','PLabelMeridian','west', ...
      'MLabelLocation',5,'PLabelLocation',2.5, ...
      'GLineStyle','--','GColor',[0.5 0.5 0.5],'GLineWidth',0.4, ...
      'FontName','Times New Roman','FontSize',7);
axis off;
setm(gca,'FFaceColor',[0.95 0.98 1.0]);
geoshow(land,'FaceColor',[0.85 0.92 0.85],'EdgeColor',[0.5 0.5 0.5],'LineWidth',0.4);
hold on;
pcolorm(lat_f,lon_f,Z_cnt); shading interp;
colormap(gca,CMAP_HOT); clim([0 14]);
geoshow(land,'FaceColor','none','EdgeColor',[0.1 0.1 0.1],'LineWidth',0.9);
filled_markers(station_lats,station_lons,double(detect_count),0,14,CMAP_HOT,6);
cb=colorbar('southoutside'); cb.Label.String='No. storms detected'; cb.FontSize=9;
title('(a) Detection Count  [|z| > 2.0]','FontSize',10,'FontWeight','bold', ...
      'Units','normalized','Position',[0.5 1.02 0]);

% ---- 3b ----
axes('Position',[0.54 0.50 0.42 0.42]);
axesm('MapProjection','lambert','MapLatLimit',MAP_LAT,'MapLonLimit',MAP_LON, ...
      'Frame','on','Grid','on', ...
      'MeridianLabel','on','ParallelLabel','on', ...
      'MLabelParallel','south','PLabelMeridian','west', ...
      'MLabelLocation',5,'PLabelLocation',2.5, ...
      'GLineStyle','--','GColor',[0.5 0.5 0.5],'GLineWidth',0.4, ...
      'FontName','Times New Roman','FontSize',7);
axis off;
setm(gca,'FFaceColor',[0.95 0.98 1.0]);
geoshow(land,'FaceColor',[0.85 0.92 0.85],'EdgeColor',[0.5 0.5 0.5],'LineWidth',0.4);
hold on;
pcolorm(lat_f,lon_f,Z_mz); shading interp;
colormap(gca,CMAP_PAR); clim([1 6]);
geoshow(land,'FaceColor','none','EdgeColor',[0.1 0.1 0.1],'LineWidth',0.9);
filled_markers(station_lats,station_lons,mean_peak_z,1,6,CMAP_PAR,6);
cb2=colorbar('southoutside'); cb2.Label.String='Mean peak |z|'; cb2.FontSize=9;
title('(b) Mean Peak |z|  (14 storms)','FontSize',10,'FontWeight','bold', ...
      'Units','normalized','Position',[0.5 1.02 0]);

% ---- 3c: Detection rate — xline HandleVisibility off, clean legend ----
axes('Position',[0.07 0.06 0.38 0.36]);
hold on; grid on; box on;
thresh_vec = 0.5:0.1:4.5;
h_lines = gobjects(3,1);
for ci=1:3
    cidx_ci = cl_groups{ci};
    pz_ci = peak_z(:,cidx_ci);
    dr = arrayfun(@(thr) mean(pz_ci(:)>thr,'omitnan')*100, thresh_vec);
    h_lines(ci) = plot(thresh_vec,dr,'-o','Color',cl_colors{ci},'LineWidth',1.8, ...
                       'MarkerSize',4);
end
xl = xline(Z_DETECT,'--k','LineWidth',1.2, ...
           'Label','\gamma = 2.0','LabelVerticalAlignment','bottom', ...
           'FontSize',8,'HandleVisibility','off');
xlabel('Detection Threshold \gamma','FontSize',10);
ylabel('Detection Rate (%)','FontSize',10);
title('(c) Detection Rate vs. Threshold','FontSize',10,'FontWeight','bold');
legend(h_lines, cl_labels, 'Location','southwest','FontSize',9,'Box','on');
xlim([0.5 4.5]); ylim([0 100]);

% ---- 3d: Per-storm bar — clean legend, no data1 ----
axes('Position',[0.56 0.06 0.40 0.36]);
hold on; grid on; box on;
bar_c = zeros(N_STORMS,3);
for d=1:N_STORMS
    if storm_kp(d)<7.0, bar_c(d,:)=cl_colors{1};
    elseif storm_kp(d)<8.0, bar_c(d,:)=cl_colors{2};
    else, bar_c(d,:)=cl_colors{3}; end
end
b=bar(1:N_STORMS,storm_det_cnt,'FaceColor','flat','EdgeColor','k','LineWidth',0.5);
b.CData=bar_c;
xticks(1:N_STORMS); xticklabels(storm_ids); xtickangle(50);
ylabel('Stations detected  (of 22)','FontSize',9);
title(sprintf('(d) Per-Storm Detection  [|z| > %.1f]',Z_DETECT), ...
      'FontSize',10,'FontWeight','bold');
ylim([0 23]); yticks(0:2:22);
h_leg = gobjects(3,1);
for ci=1:3
    h_leg(ci) = patch(NaN,NaN,cl_colors{ci},'EdgeColor','k','LineWidth',0.5);
end
legend(h_leg, cl_labels, 'FontSize',9,'Location','northwest','Box','on');

savefig(fig3,fullfile(FIG_DIR,'Fig3_ZScore_Detection.fig'));
fprintf('  Saved Fig3\n');

%% ============================================================
%  FIGURE 4: ΔTEC MAPS 3x3
%% ============================================================
fprintf('Generating Fig4...\n');

plot_storms = idx_G4;
plot_hours  = [6, 12, 18];
clim_dtec   = [-60, 60];
n_rows = length(plot_storms);
n_cols = length(plot_hours);

fprintf('  Pre-computing double Kriging...\n');
Z_panels = cell(n_rows,n_cols);
for ri=1:n_rows
    for ci=1:n_cols
        vals = squeeze(dTEC(plot_hours(ci),plot_storms(ri),:));
        Z_panels{ri,ci} = ordinary_krig(station_lons,station_lats,vals, ...
                                         lon_f,lat_f, ...
                                         clim_dtec(1),clim_dtec(2));
        fprintf('    Row %d Col %d done\n',ri,ci);
    end
end

fig4 = figure('Units','inches','Position',[0.5 0.5 11.0 10.0], ...
              'Color','w','Name','Fig4_Kriging_dTEC_Maps');

lm=0.07; rm=0.11; tm=0.08; bm=0.06;
h_gap=0.025; v_gap=0.03;
pw=(1-lm-rm-(n_cols-1)*h_gap)/n_cols;
ph=(1-tm-bm-(n_rows-1)*v_gap)/n_rows;

for ri=1:n_rows
    d = plot_storms(ri);
    for ci=1:n_cols
        h_ut = plot_hours(ci);
        lp = lm+(ci-1)*(pw+h_gap);
        bp = bm+(n_rows-ri)*(ph+v_gap);

        axes('Position',[lp bp pw ph]);
        axesm('MapProjection','lambert','MapLatLimit',MAP_LAT,'MapLonLimit',MAP_LON, ...
              'Frame','on','Grid','on', ...
              'MeridianLabel','on','ParallelLabel','on', ...
              'MLabelParallel','south','PLabelMeridian','west', ...
              'MLabelLocation',5,'PLabelLocation',2.5, ...
              'GLineStyle','--','GColor',[0.5 0.5 0.5],'GLineWidth',0.4, ...
              'FontName','Times New Roman','FontSize',7);
        axis off;
        setm(gca,'FFaceColor',[0.95 0.98 1.0]);
        geoshow(land,'FaceColor',[0.85 0.92 0.85],'EdgeColor',[0.5 0.5 0.5],'LineWidth',0.3);
        hold on;

        Z = Z_panels{ri,ci};
        pcolorm(lat_f,lon_f,Z); shading interp;
        colormap(gca,CMAP_BWR); clim(clim_dtec);

        geoshow(land,'FaceColor','none','EdgeColor',[0.1 0.1 0.1],'LineWidth',0.8);

        vals = squeeze(dTEC(h_ut,d,:));
        filled_markers(station_lats,station_lons,vals, ...
                       clim_dtec(1),clim_dtec(2),CMAP_BWR,3);

        if ri==1
            title(sprintf('%02d:00 UT',h_ut),'FontSize',11,'FontWeight','bold', ...
                  'Units','normalized','Position',[0.5 1.04 0]);
        end
        if ci==1
            text(-0.08,0.5,storm_ids{d},'Units','normalized','Rotation',90, ...
                 'HorizontalAlignment','center','FontSize',10,'FontWeight','bold');
        end
    end
end

cb_ax = axes('Position',[1-rm+0.03 bm 0.022 1-tm-bm]);
colormap(cb_ax,CMAP_BWR); caxis(cb_ax,clim_dtec);
cb4=colorbar(cb_ax,'eastoutside');
cb4.Label.String='\DeltaTEC (%)';
cb4.FontSize=11; cb4.Label.FontSize=11;
axis(cb_ax,'off');

annotation('textbox',[0.05 0.955 0.90 0.038], ...
    'String','\DeltaTEC (%) — Ordinary Kriging  |  G4 Storm Events (K_p \geq 8.0)', ...
    'FontSize',12,'FontWeight','bold','EdgeColor','none', ...
    'HorizontalAlignment','center');

savefig(fig4,fullfile(FIG_DIR,'Fig4_Kriging_dTEC_Maps.fig'));
fprintf('  Saved Fig4\n');

%% ============================================================
%  FIGURE 5: SPATIO-TEMPORAL HEATMAP
%% ============================================================
fprintf('Generating Fig5...\n');

[~,lat_sort_idx] = sort(station_lats,'ascend');
sorted_ids  = station_ids(lat_sort_idx);
sorted_lats = station_lats(lat_sort_idx);

fig5 = figure('Units','inches','Position',[0.5 0.5 10.0 7.0], ...
              'Color','w','Name','Fig5_Spatiotemporal_Heatmap');

class_titles = {'(a) G2  (K_p 6.3–6.6,  n=8)', ...
                '(b) G3  (K_p 7.0–7.7,  n=3)', ...
                '(c) G4  (K_p 8.0–8.3,  n=3)'};

for ci=1:3
    ax5 = subplot(1,3,ci);
    cidx = cl_groups{ci};
    mat  = squeeze(nanmean(dTEC(:,cidx,:),2));
    mat_sorted = mat(:,lat_sort_idx)';
    h_orig = 0.5:1:23.5;
    h_fine = 0:0.25:24;
    mat_fine = NaN(N_ST,length(h_fine));
    for s2=1:N_ST
        mat_fine(s2,:) = interp1(h_orig,mat_sorted(s2,:),h_fine,'pchip');
    end
    imagesc(ax5,h_fine,1:N_ST,mat_fine);
    set(ax5,'YDir','normal');
    colormap(ax5,CMAP_BWR); clim(ax5,[-60 60]);
    hold(ax5,'on');
    y_37 = sum(sorted_lats<37.5)+0.5;
    y_40 = sum(sorted_lats<40.0)+0.5;
    plot(ax5,[0 24],[y_37 y_37],'--k','LineWidth',1.2);
    plot(ax5,[0 24],[y_40 y_40],'--k','LineWidth',1.2);
    text(ax5,0.4,y_37+0.35,'37.5°N','FontSize',7.5,'FontWeight','bold');
    text(ax5,0.4,y_40+0.35,'40.0°N','FontSize',7.5,'FontWeight','bold');
    xticks(ax5,0:6:24);
    xlabel(ax5,'UT (hour)','FontSize',10);
    yticks(ax5,1:N_ST); yticklabels(ax5,sorted_ids);
    set(ax5,'FontSize',8,'Box','on','XLim',[0 24],'YLim',[0.5 N_ST+0.5]);
    title(ax5,class_titles{ci},'FontSize',10,'FontWeight','bold');
    cb5=colorbar(ax5,'eastoutside');
    cb5.Label.String='\DeltaTEC (%)'; cb5.FontSize=9;
end
sgtitle('Spatio-Temporal \DeltaTEC (%)  —  GNSS Array Response  (South \rightarrow North)', ...
        'FontSize',12,'FontWeight','bold');

savefig(fig5,fullfile(FIG_DIR,'Fig5_Spatiotemporal_Heatmap.fig'));
fprintf('  Saved Fig5\n');

%% ============================================================
%  FIGURE 6: LATITUDINAL GRADIENT + SPEARMAN MAP
%  subplot(1,2) ensures equal panel sizes
%% ============================================================
fprintf('Generating Fig6...\n');

r_kp = NaN(N_ST,1); p_kp = NaN(N_ST,1);
for s=1:N_ST
    valid_s = ~isnan(peak_dTEC(s,:));
    if sum(valid_s)>=5
        kp_v = storm_kp(valid_s); kp_v=kp_v(:);
        dtv  = peak_dTEC(s,valid_s); dtv=dtv(:);
        [r_kp(s),p_kp(s)] = corr(kp_v,dtv,'Type','Spearman');
    end
end

fig6 = figure('Units','inches','Position',[0.5 0.5 12.0 5.5], ...
              'Color','w','Name','Fig6_Gradient_Correlation');

% ---- 6a: Scatter — subplot for equal size ----
subplot(1,2,1);
hold on; grid on; box on;
h_sc = gobjects(3,1);
for ci=1:3
    cidx = cl_groups{ci};
    lr = repmat(station_lats,1,length(cidx));
    vr = peak_dTEC(:,cidx);
    h_sc(ci) = scatter(lr(:),vr(:),25,cl_colors{ci}, ...
                       'filled','MarkerFaceAlpha',0.70);
end
all_lats  = repmat(station_lats,1,N_STORMS);
valid_all = ~isnan(peak_dTEC(:));
p_fit = polyfit(all_lats(valid_all),peak_dTEC(valid_all),1);
x_fit = linspace(35,43,100);
plot(x_fit,polyval(p_fit,x_fit),'k-','LineWidth',2.5);
[r_lat,p_lat] = corr(all_lats(valid_all),peak_dTEC(valid_all),'Type','Spearman');
text(35.2,max(peak_dTEC(valid_all))*0.88, ...
     sprintf('r_s = %.2f,  p = %.3f',r_lat,p_lat),'FontSize',11,'FontWeight','bold');
xlabel('Latitude (°N)','FontSize',11);
ylabel('Peak \DeltaTEC (%)','FontSize',11);
title('(a) Latitudinal Gradient of Storm Response','FontSize',11,'FontWeight','bold');
legend(h_sc,{'G2','G3','G4'},'FontSize',10,'Location','best','Box','on');
xlim([35 43]); set(gca,'FontSize',10);

% ---- 6b: Bubble map — subplot for equal size ----
subplot(1,2,2);
axesm('MapProjection','eqdcylin','MapLatLimit',MAP_LAT,'MapLonLimit',MAP_LON, ...
      'Frame','on','Grid','off', ...
      'MeridianLabel','on','ParallelLabel','on', ...
      'MLabelParallel','south','PLabelMeridian','west', ...
      'MLabelLocation',5,'PLabelLocation',2.5, ...
      'FontName','Times New Roman','FontSize',8);
axis off;
geoshow(land,'FaceColor',[0.85 0.92 0.85],'EdgeColor',[0.5 0.5 0.5],'LineWidth',0.4);
hold on;
for s=1:N_ST
    if isnan(r_kp(s)), continue; end
    bsize = max(abs(r_kp(s))*18,5);
    if r_kp(s)>=0, fc=[0.85 0.10 0.10]; else, fc=[0.10 0.25 0.85]; end
    plotm(station_lats(s),station_lons(s),'o', ...
          'MarkerFaceColor',fc,'MarkerEdgeColor','k', ...
          'MarkerSize',bsize,'LineWidth',0.8);
    if ~isnan(p_kp(s)) && p_kp(s)<0.05
        plotm(station_lats(s),station_lons(s),'o', ...
              'MarkerFaceColor','none','MarkerEdgeColor','k', ...
              'MarkerSize',bsize+2.5,'LineWidth',1.5);
    end
    textm(station_lats(s)+0.13,station_lons(s)+0.25, ...
          sprintf('%.2f',r_kp(s)),'FontSize',7);
end
geoshow(land,'FaceColor','none','EdgeColor',[0.05 0.05 0.05],'LineWidth',0.8);
plotm(36.0,26.0,'o','MarkerFaceColor',[0.85 0.10 0.10],'MarkerEdgeColor','k','MarkerSize',10);
textm(36.0,27.1,'r > 0','FontSize',9);
plotm(35.3,26.0,'o','MarkerFaceColor',[0.10 0.25 0.85],'MarkerEdgeColor','k','MarkerSize',10);
textm(35.3,27.1,'r < 0','FontSize',9);
textm(34.7,25.5,'(outline: p < 0.05)','FontSize',8,'Color',[0.2 0.2 0.2]);
title('(b) Spearman r(K_p, Peak \DeltaTEC)','FontSize',11,'FontWeight','bold');

savefig(fig6,fullfile(FIG_DIR,'Fig6_Gradient_Correlation.fig'));
fprintf('  Saved Fig6\n');

%% ============================================================
%  FIGURE 7: SEASONAL ANALYSIS
%  Box plots: peak ΔTEC distribution per season per storm class
%  + Seasonal mean ΔTEC time series (UT hour) for each class
%% ============================================================
fprintf('Generating Fig7...\n');

seasons     = {'Spring','Summer','Autumn','Winter'};
seas_colors = {[0.20 0.75 0.20],[0.95 0.65 0.00], ...
               [0.80 0.35 0.10],[0.20 0.50 0.90]};

% Season index for each storm
seas_idx = zeros(N_STORMS,1);
for d=1:N_STORMS
    seas_idx(d) = find(strcmp(storm_season{d},seasons));
end

fig7 = figure('Units','inches','Position',[0.5 0.5 10.0 8.0], ...
              'Color','w','Name','Fig7_Seasonal_Analysis');

% ---- 7a: Box plot — peak ΔTEC by season, all stations ----
ax7a = subplot(2,2,[1 2]);
hold on; grid on; box on;

% Collect peak |ΔTEC| per season
seas_data   = cell(1,4);
seas_labels = cell(1,4);
for si=1:4
    didx = find(seas_idx==si);
    if isempty(didx)
        seas_data{si}   = NaN;
    else
        vals = peak_dTEC(:,didx);
        seas_data{si}   = vals(:);
        seas_data{si}   = seas_data{si}(~isnan(seas_data{si}));
    end
    seas_labels{si} = sprintf('%s\n(n=%d)', seasons{si}, sum(seas_idx==si));
end

% Draw box plots manually for color control
positions = [1 2 3 4];
for si=1:4
    if length(seas_data{si}) < 2, continue; end
    h = boxplot(ax7a, seas_data{si}, 'Positions', positions(si), ...
                'Widths', 0.5, 'Colors', seas_colors{si}, ...
                'Symbol', '+');
    set(h,'LineWidth',1.5);
end

% Overlay individual points
for si=1:4
    if length(seas_data{si}) < 2, continue; end
    jitter = (rand(size(seas_data{si}))-0.5)*0.2;
    scatter(ax7a, positions(si)+jitter, seas_data{si}, 12, ...
            seas_colors{si}, 'filled', 'MarkerFaceAlpha', 0.4);
end

% Kruskal-Wallis test
valid_seas = find(cellfun(@(x) length(x)>=2, seas_data));
if length(valid_seas) >= 2
    all_vals  = vertcat(seas_data{valid_seas});
    all_grps  = [];
    for si = valid_seas
        all_grps = [all_grps; repmat(si, length(seas_data{si}), 1)];
    end
    [p_kw, ~] = kruskalwallis(all_vals, all_grps, 'off');
    text(ax7a, 0.98, 0.96, sprintf('Kruskal-Wallis: p = %.3f', p_kw), ...
         'Units','normalized','HorizontalAlignment','right', ...
         'FontSize',9,'FontWeight','bold');
end

xticks(ax7a, positions);
xticklabels(ax7a, seasons);
ylabel(ax7a, 'Peak \DeltaTEC (%)','FontSize',10);
title(ax7a, '(a) Seasonal Distribution of Peak \DeltaTEC — All Stations', ...
      'FontSize',10,'FontWeight','bold');
set(ax7a,'FontSize',9);
legend(ax7a,'off');  % boxplot otomatik legend'ını kapat

% ---- 7b: Seasonal mean ΔTEC time series ----
ax7b = subplot(2,2,3);
hold(ax7b,'on'); grid(ax7b,'on'); box(ax7b,'on');

hours_ax = 0.5:1:23.5;
seas_group = {'Spring','Summer + Autumn','Winter'};
seas_didx  = {find(seas_idx==1), find(seas_idx==2 | seas_idx==3), find(seas_idx==4)};
seas_gcols = {[0.20 0.75 0.20],[0.95 0.50 0.05],[0.20 0.50 0.90]};

h_lines7 = gobjects(3,1);
for gi=1:3
    didx_g = seas_didx{gi};
    if isempty(didx_g), continue; end
    mat = squeeze(nanmean(dTEC(:, didx_g, :), 3));
    mu  = nanmean(mat, 2);
    se  = nanstd(mat,0,2) / sqrt(size(mat,2));
    fill(ax7b, [hours_ax fliplr(hours_ax)], ...
         [(mu+se)' fliplr((mu-se)')], ...
         seas_gcols{gi}, 'FaceAlpha',0.15,'EdgeColor','none', ...
         'HandleVisibility','off');
    h_lines7(gi) = plot(ax7b, hours_ax, mu, '-', ...
                        'Color',seas_gcols{gi},'LineWidth',2.0);
end
yline(ax7b, 0,'--k','LineWidth',0.8,'HandleVisibility','off');
xlabel(ax7b,'UT (hour)','FontSize',10);
ylabel(ax7b,'Mean \DeltaTEC (%)','FontSize',10);
title(ax7b,'(b) Seasonal Mean \DeltaTEC — All Stations','FontSize',10,'FontWeight','bold');
legend(ax7b, h_lines7, seas_group, 'Location','best','FontSize',9,'Box','on');
xticks(ax7b,0:6:24); xlim(ax7b,[0 24]);
set(ax7b,'FontSize',9);

% ---- 7c: Seasonal storm count + mean Kp ----
ax7c = subplot(2,2,4);
hold on; grid on; box on;

seas_n  = cellfun(@length, seas_didx);
seas_kp = zeros(1,3);
for gi=1:3
    if ~isempty(seas_didx{gi})
        seas_kp(gi) = mean(storm_kp(seas_didx{gi}));
    end
end

yyaxis left
b7 = bar(1:3, seas_n, 0.5, 'FaceColor','flat','EdgeColor','k','LineWidth',0.6);
for gi=1:3, b7.CData(gi,:)=seas_gcols{gi}; end
ylabel('Number of storm events','FontSize',10);
ylim([0 max(seas_n)+2]);

yyaxis right
plot(1:3, seas_kp,'-o','Color',[0.4 0.4 0.4],'LineWidth',1.8, ...
     'MarkerSize',7,'MarkerFaceColor',[0.4 0.4 0.4]);
ylabel('Mean K_p','FontSize',10);
ylim([5 9]);

xticks(1:3); xticklabels(seas_group);
title(ax7c,'(c) Storm Count and Mean K_p by Season','FontSize',10,'FontWeight','bold');
set(ax7c,'FontSize',9);

sgtitle('Seasonal Dependence of Ionospheric Storm Response over Turkey', ...
        'FontSize',11,'FontWeight','bold');

savefig(fig7,fullfile(FIG_DIR,'Fig7_Seasonal_Analysis.fig'));
fprintf('  Saved Fig7\n');

%% ============================================================
%  SAVE
%% ============================================================
save('TEC_TSP_results.mat', ...
     'dTEC','z_score','peak_dTEC','peak_z','r_kp','p_kp', ...
     'storm_det_cnt','station_ids','station_lats','station_lons', ...
     'storm_kp','storm_class','storm_season','storm_ids', ...
     'TEC_h_storm','TEC_h_quiet','idx_G2','idx_G3','idx_G4', ...
     'lon_f','lat_f','land','Z_panels');
fprintf('\n=== Done. Figures in ./%s/ ===\n',FIG_DIR);

%% ============================================================
%  LOCAL FUNCTIONS
%% ============================================================

function Z = ordinary_krig(lons,lats,vals,lon_f,lat_f,vmin,vmax)
%ORDINARY_KRIG  Gaussian Process Regression (Ordinary Kriging).
%  Uses MATLAB fitrgp with Matern 5/2 kernel.
    valid = ~isnan(vals) & ~isinf(vals);
    if sum(valid) < 5
        Z = NaN(size(lon_f));
        return
    end
    X = [lons(valid) lats(valid)];
    Y = vals(valid);
    try
        mdl = fitrgp(X, Y, ...
                     'KernelFunction','matern52', ...
                     'BasisFunction','constant', ...
                     'FitMethod','exact', ...
                     'PredictMethod','exact', ...
                     'KernelParameters',[5.0, std(Y)+eps], ...
                     'Standardize',true);
    catch
        mdl = fitrgp(X, Y, ...
                     'KernelFunction','squaredexponential', ...
                     'BasisFunction','constant', ...
                     'Standardize',true);
    end
    Xpred = [lon_f(:) lat_f(:)];
    [Z_vec,~] = predict(mdl, Xpred);
    Z = reshape(Z_vec, size(lon_f));
    Z(Z < vmin) = vmin;
    Z(Z > vmax) = vmax;
end

function filled_markers(lats,lons,vals,vmin,vmax,cmap,msize)
    n = size(cmap,1);
    for k=1:length(lats)
        v = vals(k);
        if isnan(v), col=[0.6 0.6 0.6];
        else
            idx = round((v-vmin)/(vmax-vmin)*(n-1))+1;
            idx = max(1,min(n,idx));
            col = cmap(idx,:);
        end
        plotm(lats(k),lons(k),'o', ...
              'MarkerFaceColor',col,'MarkerEdgeColor','k', ...
              'MarkerSize',msize,'LineWidth',0.6);
    end
end

function cmap = div_bwr_cmap(n)
    half = floor(n/2);
    b2w = [linspace(0,1,half)', linspace(0,1,half)', linspace(0.90,1,half)'];
    w2r = [linspace(1,0.90,n-half)', linspace(1,0,n-half)', linspace(1,0,n-half)'];
    cmap = [b2w; w2r];
end

function cmap = hot_r_cmap(n)
    cmap = [linspace(1,0.55,n)', linspace(1,0,n)', linspace(1,0,n)'];
end