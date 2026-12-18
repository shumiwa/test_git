%% plot_alpha.m
% Plot time vs. alpha for a requested condition from alpha_results.mat
% (created by compute_alpha.m). The condition is the column number of the
% alpha matrix, entered by the user. Also plots the probability density
% function (PDF) and cumulative distribution function (CDF) of the void
% fraction for the same condition.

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
% ---- PDF / CDF of the void fraction --------------------------------------
plotPDF  = true;                                % probability density function figure
plotCDF  = true;                                % cumulative distribution function figure
nGrid    = 501;                                 % points on the 0-1 void-fraction axis
showMeasured = true;                            % overlay the measured (histogram) PDF/CDF
binW     = 0.02;                                % bin width of the measured PDF [-]
% Title 'UH-<run> (jf=..., jg=...)': give jf/jg per condition (column), or leave
% empty to use J_f_all / J_g_all from alpha_results.mat if saved there.
runPrefix = 'UH-';
J_f_all   = [];                                 % e.g. [0.10 0.20 ...] [m/s]
J_g_all   = [];                                 % e.g. [0.90 0.80 ...] [m/s]
tempsigdig_f = 3;                               % significant digits of jf in title
tempsigdig_g = 3;                               % significant digits of jg in title
savePlots = false;                              % true: save the figures as PNG files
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

%% PDF and CDF of the void fraction
% Normal distribution with the mean and standard deviation of alpha(t),
% evaluated on a 0-1 void-fraction grid. The formulas are identical to
% normpdf/normcdf (no Statistics Toolbox needed).
alpha_arch     = S.alpha(:, col);
alpha_arch     = alpha_arch(isfinite(alpha_arch));
alpha_arch_avg = mean(alpha_arch);
alpha_arch_std = std(alpha_arch);
if alpha_arch_std == 0
    error('alpha is constant for condition %d; PDF/CDF cannot be computed.', col);
end
step   = 1/(nGrid - 1);
alpha1 = (0:step:1)';
z      = (alpha1 - alpha_arch_avg)/alpha_arch_std;
pdf    = exp(-0.5*z.^2)/(alpha_arch_std*sqrt(2*pi));     % = normpdf(alpha1, avg, std)
cdf    = 0.5*erfc(-z/sqrt(2));                           % = normcdf(alpha1, avg, std)

% Title: UH-<run> (jf=..m/s, jg=..m/s), as in the original script
if isempty(J_f_all) && isfield(S, 'J_f_all'), J_f_all = S.J_f_all; end
if isempty(J_g_all) && isfield(S, 'J_g_all'), J_g_all = S.J_g_all; end
irun = col;
if numel(J_f_all) >= irun && numel(J_g_all) >= irun
    pdfTitle = strcat(runPrefix, num2str(irun), ' ({\itj}_f=', ...
        num2str(J_f_all(irun), tempsigdig_f), 'm/s', ', {\itj}_g=', ...
        num2str(J_g_all(irun), tempsigdig_g), 'm/s)');
else
    pdfTitle = strcat(runPrefix, num2str(irun));
end
fprintf('alpha: mean = %.4f, std = %.4f\n', alpha_arch_avg, alpha_arch_std);

% ---- PDF ----
if plotPDF
    hPdf = figure;
    plot(alpha1, pdf, 'b-');
    if showMeasured
        hold on;
        histogram(alpha_arch, 'BinEdges', 0:binW:1, 'Normalization', 'pdf', ...
                  'DisplayStyle', 'stairs', 'EdgeColor', 'k');
        hold off;
        legend('Normal fit', 'Measured', 'Location', 'best');
    end
    xlim([0, 1]);
    xlabel(strcat('Void Fraction  {\it\alpha} ({\itt}), [-]'))
    ylabel('PDF')
    title(pdfTitle, 'fontsize', 8)
end

% ---- CDF ----
if plotCDF
    hCdf = figure;
    plot(alpha1, cdf, 'b-');
    if showMeasured
        hold on;
        aSorted = sort(alpha_arch);
        stairs(aSorted, (1:numel(aSorted))'/numel(aSorted), 'k-');
        hold off;
        legend('Normal fit', 'Measured', 'Location', 'best');
    end
    xlim([0, 1]);
    ylim([0, 1]);
    xlabel(strcat('Void Fraction  {\it\alpha} ({\itt}), [-]'))
    ylabel('CDF')
    title(pdfTitle, 'fontsize', 8)
end

%% Optional: save the figures
if savePlots
    saveas(hTime, sprintf('alpha_condition_%d.png', col));
    if plotPDF, saveas(hPdf, sprintf('alpha_pdf_condition_%d.png', col)); end
    if plotCDF, saveas(hCdf, sprintf('alpha_cdf_condition_%d.png', col)); end
end
