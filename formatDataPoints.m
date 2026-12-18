%% formatDataPoints.m
% Restyle the data points on the flow regime map drawn by
% rodBundleFlowRegimeMap.m.
%
% Usage:
%   1) run rodBundleFlowRegimeMap      (draws the map, leaves in/crv/p in the workspace;
%                                       run automatically if not done yet)
%   2) edit the FORMAT OPTIONS below
%   3) run formatDataPoints            (re-run as often as you like)
%   Both files must be the same (latest) version and in the same folder.
%
% Works with any number of datasets in in.userData (struct array).
% Three ways to style the points (fmt.mode):
%   'regime' : colour/marker by the flow regime the Liu-Hibiki model predicts
%              at each point (B, F, CB, CT, C, A), in the style of the paper
%   'jf'     : one series per nominal liquid velocity (jf rounded to fmt.jfStep)
%   'group'  : your own grouping: fmt.groupID (one integer per point) and
%              fmt.groups (one style per integer)
%
% Requires MATLAB R2016b or later.

% Draw the map first if it is not in the workspace (the main script runs
% 'clear', so this must come before the options below).
if ~exist('in', 'var') || ~exist('crv', 'var') || ...
        isempty(findobj(groot, 'Type', 'axes', 'Tag', 'regimeMap'))
    fprintf('Map not found in the workspace: running rodBundleFlowRegimeMap.m ...\n');
    rodBundleFlowRegimeMap;
end

%% ========================= FORMAT OPTIONS =============================
fmt.mode       = 'regime';   % 'regime' | 'jf' | 'group'
fmt.markerSize = 6;          % default marker size [pt]
fmt.lineWidth  = 1.0;        % marker edge width
fmt.zeroToAxis = true;       % jg or jf = 0: draw on the axis limit (log axes)
fmt.legendLocation = 'southeast';
fmt.legendFontSize = 10;
fmt.printTable = true;       % print each point with its predicted regime
fmt.exportCSV  = '';         % e.g. 'data_with_regime.csv' to save; '' = no file
fmt.exportFig  = '';         % e.g. 'regime_map.png' to save the figure; '' = no file

% ---- 'regime' mode: style of each predicted regime ------------------------
%        name   label                    marker  edge color         filled
fmt.regimeStyle = { ...
    'B',  'Bubbly (B)',               's', [0 0 0],          false; ...
    'F',  'Finely dispersed (F)',     'p', [0.49 0.18 0.56], true;  ...
    'CB', 'Cap bubbly (CB)',          'd', [0 0 1],          true;  ...
    'CT', 'Cap turbulent (CT)',       '^', [0.47 0.67 0.19], false; ...
    'C',  'Churn (C)',                '^', [0 0.5 0],        true;  ...
    'A',  'Annular (A)',              'o', [1 0 0],          true};

% ---- 'jf' mode -------------------------------------------------------------
fmt.jfStep   = 0.1;          % jf values are grouped to the nearest multiple [m/s]
fmt.jfMarker = 'o';
fmt.jfColormap = @lines;     % e.g. @lines, @parula, @turbo

% ---- 'regime' mode with several datasets -----------------------------------
% true : colour = predicted regime, marker = dataset (in.userData(k).marker)
% false: all datasets pooled, marker and colour from fmt.regimeStyle
fmt.regimeByDataset = true;

% ---- 'group' mode ----------------------------------------------------------
% fmt.groupID = [] : one group per dataset, styled as in.userData (default).
% Otherwise one integer per data point, in the order of all datasets stacked
% (in.userData(1) points first, then in.userData(2), ...), styled by fmt.groups.
fmt.groupID = [];
%            label     marker  edge color          filled
fmt.groups = { ...
    'Group 1', 'o', [0.85 0.33 0.10], false; ...
    'Group 2', 's', [0 0.45 0.74],    true;  ...
    'Group 3', 'd', [0.47 0.67 0.19], false};
%% ======================================================================

% ---- Checks -----------------------------------------------------------------
if ~exist('in', 'var') || ~exist('crv', 'var')
    error(['Variables in/crv were not created. Check that rodBundleFlowRegimeMap.m ' ...
           'ran to the end without errors (use Run or F5, not Run Section).']);
end
if ~isfield(crv, 'raw')
    error(['crv.raw is missing: your rodBundleFlowRegimeMap.m is an older version. ' ...
           'Replace it with the latest version (it stores crv.raw in transitionCurves).']);
end
if ~isfield(in, 'userData') || isempty(in.userData)
    error('No data: in.userData is empty in rodBundleFlowRegimeMap.m.');
end
ax = findobj(groot, 'Type', 'axes', 'Tag', 'regimeMap');
if isempty(ax), error('Flow regime map figure not found; re-run the main script.'); end
ax = ax(1); hold(ax, 'on');

% Stack all datasets; dsID = dataset number of each point
ds   = in.userData(:);
nDs  = numel(ds);
jgD  = []; jfD = []; dsID = [];
for k = 1:nDs
    assert(numel(ds(k).jg) == numel(ds(k).jf), ...
           'Dataset %d: jg and jf must have the same length.', k);
    jgD  = [jgD;  ds(k).jg(:)];                    %#ok<AGROW>
    jfD  = [jfD;  ds(k).jf(:)];                    %#ok<AGROW>
    dsID = [dsID; k*ones(numel(ds(k).jg), 1)];     %#ok<AGROW>
end
nD = numel(jgD);

% ---- Predicted regime of every point -----------------------------------------
regime = classifyRegime(jgD, jfD, crv.raw);

% ---- Plot positions (zero velocities on the axis limit) ----------------------
xP = jgD; yP = jfD;
show = true(nD, 1);
if fmt.zeroToAxis
    xP(xP <= 0) = in.jgRange(1);  yP(yP <= 0) = in.jfRange(1);
else
    show = jgD > 0 & jfD > 0;
end

% ---- Remove the previous data markers and legend -----------------------------
delete(findobj(ax, 'Tag', 'userData'));
legend(ax, 'off');

% ---- Draw ---------------------------------------------------------------------
h = gobjects(0); names = {};
switch lower(fmt.mode)
    case 'regime'
        split = fmt.regimeByDataset && nDs > 1;
        for d = 1:(split*nDs + ~split)
            for k = 1:size(fmt.regimeStyle, 1)
                s = show & strcmp(regime, fmt.regimeStyle{k,1});
                if split, s = s & dsID == d; end
                if ~any(s), continue; end
                sty = fmt.regimeStyle(k,3:5);
                lbl = fmt.regimeStyle{k,2};
                if split
                    sty{1} = ds(d).marker;
                    lbl = sprintf('%s, %s', lbl, ds(d).name);
                end
                h(end+1) = drawSet(ax, xP(s), yP(s), sty, fmt);     %#ok<SAGROW>
                names{end+1} = sprintf('%s (%d)', lbl, nnz(s));     %#ok<SAGROW>
            end
        end
    case 'jf'
        lev  = round(jfD/fmt.jfStep)*fmt.jfStep;
        uLev = unique(lev);
        cmap = fmt.jfColormap(numel(uLev));
        for k = 1:numel(uLev)
            s = show & lev == uLev(k);
            h(end+1) = drawSet(ax, xP(s), yP(s), {fmt.jfMarker, cmap(k,:), false}, fmt); %#ok<SAGROW>
            names{end+1} = sprintf('j_f \\approx %.2g m/s (%d)', uLev(k), nnz(s));      %#ok<SAGROW>
        end
    case 'group'
        if isempty(fmt.groupID)
            g = dsID;
            fmt.groups = [{ds.name}', {ds.marker}', {ds.color}', num2cell(false(nDs, 1))];
        else
            g = fmt.groupID(:);
        end
        assert(numel(g) == nD, 'fmt.groupID needs one entry per data point (%d).', nD);
        for k = 1:size(fmt.groups, 1)
            s = show & g == k;
            if ~any(s), continue; end
            h(end+1) = drawSet(ax, xP(s), yP(s), fmt.groups(k,2:4), fmt); %#ok<SAGROW>
            names{end+1} = sprintf('%s (%d)', fmt.groups{k,1}, nnz(s));   %#ok<SAGROW>
        end
    otherwise
        error('fmt.mode must be ''regime'', ''jf'' or ''group''.');
end
legend(h, names, 'Location', fmt.legendLocation, 'FontName', 'Times New Roman', ...
       'FontSize', fmt.legendFontSize, 'Interpreter', 'tex');

% ---- Report and export --------------------------------------------------------
fprintf('\n--- Predicted regime of the %d data points\n', nD);
[uR, ~, iR] = unique(regime);
for d = 1:nDs
    fprintf('    %s\n', ds(d).name);
    for k = 1:numel(uR)
        n = nnz(iR == k & dsID == d);
        if n > 0, fprintf('        %-3s : %d\n', uR{k}, n); end
    end
end
dsName = {ds.name}';
T = table((1:nD)', dsName(dsID), jgD, jfD, regime, ...
          'VariableNames', {'Point', 'Dataset', 'jg_m_s', 'jf_m_s', 'Regime'});
if fmt.printTable, disp(T); end
if ~isempty(fmt.exportCSV), writetable(T, fmt.exportCSV); fprintf('Saved %s\n', fmt.exportCSV); end
if ~isempty(fmt.exportFig)
    exportgraphics(ancestor(ax, 'figure'), fmt.exportFig, 'Resolution', 300);
    fprintf('Saved %s\n', fmt.exportFig);
end


%% ======================================================================
%                              LOCAL FUNCTIONS
%  ======================================================================
function h = drawSet(ax, x, y, sty, fmt)
% sty = {marker, color, filled}
    face = 'none'; if sty{3}, face = sty{2}; end
    h = plot(ax, x, y, sty{1}, 'MarkerEdgeColor', sty{2}, 'MarkerFaceColor', face, ...
             'MarkerSize', fmt.markerSize, 'LineWidth', fmt.lineWidth, ...
             'LineStyle', 'none', 'Clipping', 'off', 'Tag', 'userData');
end

function reg = classifyRegime(jg, jf, r)
% Regime predicted by the Liu-Hibiki boundaries for each (jg, jf) point.
    lin  = @(xv, yv, x) interp1(log10(xv), yv, log10(x), 'linear', 'extrap');
    jfc  = min(max(jf, r.jfv(1)), r.jfv(end));      % keep inside computed range
    jgc  = min(max(jg, r.jgv(1)), r.jgv(end));
    jgA  = 10.^lin(r.jfv, log10(r.jgA), jfc);
    okC  = isfinite(r.jgC);
    jgC  = 10.^lin(r.jfv(okC), log10(r.jgC(okC)), jfc);
    okF  = isfinite(r.jfF) & r.jgv <= r.jgX;
    jfF  = 10.^lin(r.jgv(okF), log10(r.jfF(okF)), min(jgc, r.jgX));
    jfFD = lin(r.jgv, r.jfFD, jgc);
    jfCB = lin(r.jgv, r.jfCB, jgc);
    jfB  = lin(r.jgv, r.jfB,  jgc);

    reg = repmat({'B'}, numel(jg), 1);
    isA  = jg >= jgA;
    isC  = ~isA & jg >= jgC;
    isF  = ~isA & ~isC & ((jg <= r.jgX & jf >= jfF) | (jg > r.jgX & jf >= jfFD));
    rest = ~isA & ~isC & ~isF;
    isCT = rest & jf <= jfCB;
    isCB = rest & ~isCT & jf <= jfB;
    reg(isCB) = {'CB'}; reg(isCT) = {'CT'}; reg(isF) = {'F'};
    reg(isC)  = {'C'};  reg(isA)  = {'A'};
end
