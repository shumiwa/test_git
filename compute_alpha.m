%% compute_alpha.m
% For every numbered text file (1.txt, 2.txt, ...) in a folder:
%   - extract the 2nd column (voltage signal)
%   - Y*    = (V - PureAirVoltage) / (PureWaterVoltage - PureAirVoltage)
%   - alpha = 2 * (1 - Y*) / (2 + Y*)
% and save all alpha columns in a single .mat file.
%
% Output (saved to alpha_results.mat):
%   alpha      - nSamples x nFiles matrix. Column k = alpha of file fileIdx(k).
%                Shorter files are padded with NaN at the end.
%   time       - nSamples x 1 time vector (column 1 of the first file read)
%   fileIdx    - 1 x nFiles file numbers (column k <-> fileIdx(k).txt)
%   fileNames  - 1 x nFiles cell array of file names
%   alphaMean  - 1 x nFiles time-averaged alpha for each file
%   alphaMax, alphaMin, alphaStd - 1 x nFiles max, min, std of alpha per file
%   PureAirVoltage, PureWaterVoltage - the calibration values used

clear; clc;

%% ---------------- User settings ----------------
dataFolder = pwd;        % folder containing 1.txt, 2.txt, ... (change as needed)

% Calibration voltages. Leave as [] to be asked in the Command Window.
PureAirVoltage   = [];   % e.g. 0.12
PureWaterVoltage = [];   % e.g. 4.85

outFile = fullfile(dataFolder, 'alpha_results.mat');
%% -----------------------------------------------

if isempty(PureAirVoltage)
    PureAirVoltage = input('Enter PureAirVoltage   [V]: ');
end
if isempty(PureWaterVoltage)
    PureWaterVoltage = input('Enter PureWaterVoltage [V]: ');
end
if PureWaterVoltage == PureAirVoltage
    error('PureWaterVoltage and PureAirVoltage must be different.');
end

%% Find numbered .txt files and sort them numerically (1, 2, ..., 10, 11, ...)
listing = dir(fullfile(dataFolder, '*.txt'));
names   = {listing.name};
nums    = str2double(erase(names, '.txt'));   % NaN for non-numeric names
keep    = ~isnan(nums);
names   = names(keep);
[fileIdx, order] = sort(nums(keep));
fileNames = names(order);
nFiles    = numel(fileNames);

if nFiles == 0
    error('No numbered .txt files (1.txt, 2.txt, ...) found in %s', dataFolder);
end
fprintf('Found %d files: %s ... %s\n', nFiles, fileNames{1}, fileNames{end});

%% Loop over files
alphaCell = cell(1, nFiles);
time      = [];

for k = 1:nFiles
    fname = fullfile(dataFolder, fileNames{k});

    data = readmatrix(fname, 'FileType', 'text');
    data = data(~all(isnan(data), 2), :);     % drop blank/header rows

    if size(data, 2) < 2
        warning('%s has fewer than 2 columns, skipped.', fileNames{k});
        alphaCell{k} = NaN;
        continue
    end

    V = data(:, 2);                                                   % 2nd column
    Ystar = (V - PureAirVoltage) ./ (PureWaterVoltage - PureAirVoltage);  % (1)
    alphaCell{k} = 2 .* (1 - Ystar) ./ (2 + Ystar);                  % (2)

    if isempty(time)
        time = data(:, 1);                    % keep the time vector once
    end

    fprintf('Processed %-10s (%d samples)\n', fileNames{k}, numel(V));
end

%% Assemble into one matrix: one column per file (NaN-padded if lengths differ)
nSamples = max(cellfun(@numel, alphaCell));
alpha    = NaN(nSamples, nFiles);
for k = 1:nFiles
    n = numel(alphaCell{k});
    alpha(1:n, k) = alphaCell{k};
end

alphaMean = mean(alpha, 1, 'omitnan');        % time-averaged alpha per file
alphaMax  = max(alpha, [], 1, 'omitnan');     % maximum alpha per file
alphaMin  = min(alpha, [], 1, 'omitnan');     % minimum alpha per file
alphaStd  = std(alpha, 0, 1, 'omitnan');      % standard deviation per file (N-1)

%% Save everything in a single .mat file
save(outFile, 'alpha', 'time', 'fileIdx', 'fileNames', ...
              'alphaMean', 'alphaMax', 'alphaMin', 'alphaStd', ...
              'PureAirVoltage', 'PureWaterVoltage');
fprintf('\nSaved %d x %d alpha matrix to %s\n', nSamples, nFiles, outFile);

%% Example usage afterwards
% load('alpha_results.mat');
% plot(time, alpha(:, 1)); xlabel('Time [s]'); ylabel('\alpha'); title(fileNames{1});
% plot(fileIdx, alphaMean, 'o-'); xlabel('File #'); ylabel('Mean \alpha');
