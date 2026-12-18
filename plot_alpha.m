%% plot_alpha.m
% Plot time vs. alpha for a requested condition from alpha_results.mat
% (created by compute_alpha.m). The condition is the column number of the
% alpha matrix, entered by the user. Also plots the probability density
% function (PDF) of the void fraction for the same condition.

clear; clc;

%%Set the plot parameters**************************************************
nF=1.4;
set(0,'DefaultFigureUnits','centimeters','DefaultFigurePosition',[20 2 round(nF*50) round(nF*50)])
set(0,'DefaultFigureColor',[1 1 1])
set(0,'DefaultAxesUnits','normalized','DefaultAxesPosition',[0.22 0.15 0.75 0.75])
%set(0,'DefaultAxesXTickMode','manual','DefaultAxesYTickMode','manual')
set(0,'DefaultAxesTickLength',[0.02 0.02])
set(0,'DefaultAxesXMinorTick','on','DefaultAxesYMinorTick','on')
set(0,'DefaultAxesLineWidth',ceil(nF*2),'DefaultAxesFontName','Times',...
       'DefaultAxesFontSize',ceil(nF*20),'DefaultAxesBox','on')    
set(0,'DefaultLineLineWidth',ceil(nF*2),'DefaultLineMarkerSize',ceil(nF*8))
set(0,'DefaulttextFontName','Times','DefaulttextFontSize',nF*14) 
%%Set the plot parameters**************************************************

%% ---------------- User settings ----------------
matFile = fullfile(pwd, 'alpha_results.mat');   % path to the results file
fs      = 1000;                                 % sampling frequency [Hz] (fallback only)
binW    = 0.02;                                 % PDF bin width in void fraction [-]
pdfNorm = 'probability';                        % 'probability': bar heights sum to 1
                                                % 'pdf': probability density (area = 1;
                                                %        peaks can exceed 1)
savePlots = false;                              % true: save PNG and vector PDF files
%% -----------------------------------------------

if ~isfile(matFile)
    error('Cannot find %s. Run compute_alpha.m first.', matFile);
end
S = load(matFile);
[nSamples, nCols] = size(S.alpha);

% Time vector: use the saved one, or build it from fs if missing/mismatched
if isfield(S, 'time') && numel(S.time) == nSamples
    t = S.time(:);
else
    t = (0:nSamples-1).' / fs;
end

%% Ask the user for the condition (column number)
fprintf('alpha_results.mat contains %d conditions (columns 1 to %d).\n', nCols, nCols);
col = input(sprintf('Enter condition / column number to plot (1-%d): ', nCols));

if isempty(col) || ~isscalar(col) || col ~= round(col) || col < 1 || col > nCols
    error('Column number must be an integer between 1 and %d.', nCols);
end

% File name for the title (if saved)
if isfield(S, 'fileNames')
    label = sprintf('Condition %d (%s)', col, S.fileNames{col});
else
    label = sprintf('Condition %d', col);
end

%% Plot
figure('Color', 'w');
plot(t, S.alpha(:, col), 'b-', 'LineWidth', 0.8);
ylim([0 1]);
xlim([t(1) t(end)]);
xlabel('Time, {\itt} [sec]');
ylabel('Area-averaged void fraction, \alpha [-]');
title(label, 'Interpreter', 'none');
grid on;
box on;

fprintf('Plotted %s: mean alpha = %.4f\n', label, mean(S.alpha(:, col), 'omitnan'));

hTime = gcf;

%% PDF of the void fraction: void fraction (0-1) vs. probability (0-1)
a = S.alpha(:, col);
a = a(isfinite(a));
edges = 0:binW:1;
[prob, edges] = histcounts(min(max(a, 0), 1), edges, 'Normalization', pdfNorm);
centers = edges(1:end-1) + binW/2;

hPdf = figure('Color', 'w');
bar(centers, prob, 1, 'FaceColor', [0.3 0.5 0.85], 'EdgeColor', 'k', 'LineWidth', 0.5);
xlim([0 1]);
if strcmp(pdfNorm, 'probability')
    ylim([0 1]);
    ylabel('Probability [-]');
else
    ylabel('Probability density [-]');
end
xlabel('Void fraction, \alpha [-]');
title([label ' - PDF'], 'Interpreter', 'none');
box on;

nOut = nnz(S.alpha(:, col) < 0 | S.alpha(:, col) > 1);
if nOut > 0
    fprintf('Note: %d samples outside 0-1 were counted in the end bins.\n', nOut);
end
[~, iPk] = max(prob);
fprintf('PDF: bin width %.3g, peak at alpha = %.3f (%s = %.3f)\n', ...
        binW, centers(iPk), pdfNorm, prob(iPk));

%% Optional: save the figures
if savePlots
    saveas(hTime, sprintf('alpha_condition_%d.png', col));
    saveas(hPdf,  sprintf('alpha_pdf_condition_%d.png', col));
    exportgraphics(hPdf, sprintf('alpha_pdf_condition_%d.pdf', col), ...
                   'ContentType', 'vector');      % vector PDF file (R2020a+)
end
