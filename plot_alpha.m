%% plot_alpha.m
% Plot time vs. alpha for a requested condition from alpha_results.mat
% (created by compute_alpha.m). The condition is the column number of the
% alpha matrix, entered by the user.

clear; clc;

%% ---------------- User settings ----------------
matFile = fullfile(pwd, 'alpha_results.mat');   % path to the results file
fs      = 1000;                                 % sampling frequency [Hz] (fallback only)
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
xlabel('Time [sec]');
ylabel('Area-averaged void fraction, \alpha [-]');
title(label, 'Interpreter', 'none');
grid on;
box on;

fprintf('Plotted %s: mean alpha = %.4f\n', label, mean(S.alpha(:, col), 'omitnan'));

%% Optional: save the figure
% saveas(gcf, sprintf('alpha_condition_%d.png', col));
