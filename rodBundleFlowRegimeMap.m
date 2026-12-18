%% rodBundleFlowRegimeMap.m
% Flow regime map for upward two-phase flow in a vertical rod bundle,
% based on
%   H. Liu, T. Hibiki, "Flow regime transition criteria for upward two-phase
%   flow in vertical rod bundles", Int. J. Heat Mass Transfer 108 (2017) 423-433,
%   and its corrigendum, Int. J. Heat Mass Transfer 124 (2018) 1370 (Eq. 15).
%
% Transition boundaries drawn in the <jg>-<jf> plane:
%   B  -> CB   bubbly -> cap bubbly            Eq. (15, corrected) + Eqs. (4),(5)
%   CB -> CT   cap bubbly -> cap turbulent      Eq. (17)  (<alpha> = 0.51)
%   F          finely dispersed bubbly          Eq. (22)  (critical Weber number)
%                                               Eq. (23)  (<alpha_FD> = 0.52)
%   CT -> C    cap turbulent -> churn           Eq. (24)  with sub-channel D_H, Eq. (25)
%   C  -> A    churn -> annular                 Eq. (33)  flow reversal
%                                               Eq. (34)  onset of entrainment
% Distribution parameter / drift velocity: Ozaki-Hibiki rod-bundle
% correlation, Eqs. (4), (7)-(14).
%
% The default inputs reproduce Fig. 6 of the paper (Venkateswararao et al.,
% 1982: air-water, 24 rods, P = 0.1 MPa, P0 = 17.5 mm, D0 = 12.7 mm).
%
% Requires MATLAB R2016b or later (local functions in a script).

clear; clc;

%% ========================= USER INPUT ================================
% ---- Bundle geometry -------------------------------------------------
in.D0   = 12.7e-3;          % rod outer diameter                     [m]
in.P0   = 17.5e-3;          % rod pitch (square array)               [m]
in.Nrod = 24;               % number of rods                         [-]
in.casingShape = 'circular';% casing (shroud) shape: 'square' | 'circular'
in.Lcas = 101.6e-3;         % casing inner size                      [m]
                            %   'square'  : inner side length
                            %   'circular': inner diameter
% NOTE: the paper does not state the shell diameter of the Venkateswararao
% rig; 101.6 mm (4 in) is an assumed value. Replace it with the real one.

% ---- Fluid properties (air-water, 0.1 MPa, ~20 C) ------------------------
in.P     = 0.1e6;           % system pressure (used in the label only) [Pa]
in.rhof  = 998.2;           % liquid density                         [kg/m3]
in.rhog  = 1.19;            % gas density                            [kg/m3]
in.muf   = 1.002e-3;        % liquid dynamic viscosity               [Pa s]
in.sigma = 0.0728;          % surface tension                        [N/m]
in.g     = 9.81;            % gravitational acceleration             [m/s2]
in.fluidName = 'Air-water';

% ---- Model constants (paper values; change only for sensitivity studies) --
in.alphaCBCT = 0.51;        % void fraction at CB -> CT transition, Eq. (16)
in.alphaFD   = 0.52;        % max. void fraction of finely dispersed flow, Eq. (23)
in.NWecrit   = 3.05;        % critical Weber number, Eq. (22) (gives 0.0849)
in.coefCTC   = 0.94;        % coefficient in the denominator of Eq. (24)
in.alphaRev  = 0.11;        % void-fraction offset in Eq. (33)
in.cEps      = 0.0005839;   % Reynolds number coefficient in Eq. (20)

% ---- Plot settings --------------------------------------------------------
in.jgRange = [1e-2 1e2];    % x-axis range [m/s]
in.jfRange = [1e-2 1e1];    % y-axis range [m/s]
in.nPts    = 400;           % points per curve
in.showLabels = true;       % regime labels B, F, CB, CT, C, A
in.legendText = {'Liu-Hibiki''s model', ...
                 'Data: Venkateswararao et al., (1982)'};
% Optional measured data to overlay: CSV file with three columns
%   jg [m/s], jf [m/s], regime code (1 = Bubbly, 2 = Slug/cap bubbly,
%   3 = Churn, 4 = Annular). Leave empty to skip.
in.dataFile = '';
% ---- User datasets plotted with the transition lines ----------------------
% in.userData is a struct array, one element per dataset (name, marker, color,
% size, zeroToAxis, jg, jf). Set in.userData = [] to hide all data, or delete
% one element, e.g. in.userData(1) = [];
% ---- Dataset 1 ---------------------------------------------------------------
% Points with jf <= 0 (or jg <= 0) cannot be shown
% on a log axis; with zeroToAxis = true they are drawn on the lower axis limit.
in.userData.name   = 'Measured data';
in.userData.marker = 'o';          % marker symbol
in.userData.color  = [0.85 0.33 0.10];
in.userData.size   = 6;
in.userData.zeroToAxis = true;
in.userData.jf = [ ...
    0.099541  0.099541  0.099294  0.200564  0.199823  0.200317  0.199823  0.199576 ...
    0.200317  0.200317  0.200317  0.20007   0.20007   0.199823  0.199823  0.199823 ...
    0.199823  0.20007   0.300105  0.298376  0.300105  0.301834  0.30134   0.301587 ...
    0.301093  0.301587  0.301587  0.300846  0.302575  0.302575  0.30134   0.30134 ...
    0.302081  0.40014   0.401128  0.400881  0.399893  0.399893  0.40014   0.400881 ...
    0.399893  0.400634  0.400634  0.401622  0.401375  0.40014   0.399893  0.399893 ...
    0         0         0         0.100776  0.10127   0.100529  0.200317  0.200317 ...
    0.20007   0.2964    0.300105  0.300352  0.399152  0.399646  0.397423  0.51376 ...
    0.50388   0.51376   0.099788  0.099788  0.100035  0.10127   0.099541  0.099541 ...
    0.099788  0.099541  0.099294  0.099788  0.099047  0.099294  0.100776  0.100035 ...
    0.100282  0.200317  0.199823  0.199823  0.201799  0.199576  0.199576  0.20007 ...
    0.200317  0.200317  0.20007   0.20007   0.199823  0.20007   0.200317  0.200564 ...
    0.300846  0.300105  0.299364  0.300599  0.300105  0.300352  0.300599  0.299858 ...
    0.299117  0.300105  0.300352  0.300105  0.299858  0.299364  0.299858  0.399893 ...
    0.399893  0.399399  0.400881  0.400634  0.401128  0.399893  0.399646  0.399893 ...
    0.399646  0.399893  0.399646  0.40014   0.399152  0.40014   0.100035  0.099541 ...
    0.099541  0.100035  0.100282  0.099788  0.100776  0.10127   0.100529  0.101023 ...
    0.100529  0.100529  0.099788  0.099294  0.099047  0.099788  0.101023  0.100035 ];
in.userData.jg = [ ...
    0.31122   0.31122   0.31616   0.051376  0.050882  0.050388  0.101023  0.100776 ...
    0.10127   0.152399  0.15067   0.15067   0.201305  0.200564  0.20254   0.30381 ...
    0.30875   0.30134   0.050141  0.049647  0.050388  0.101517  0.10127   0.10127 ...
    0.152893  0.152646  0.152646  0.20007   0.201799  0.202293  0.29887   0.30628 ...
    0.30134   0.049647  0.050388  0.049894  0.0988    0.101023  0.099541  0.150423 ...
    0.15067   0.151658  0.198588  0.202046  0.201552  0.30381   0.31616   0.30628 ...
    0.53352   0.5187    0.5187    0.50635   0.502645  0.50635   0.50635   0.507585 ...
    0.49894   0.51129   0.51376   0.502645  0.50882   0.50882   0.51376   0.51376 ...
    0.50388   0.51129   0.30875   0.31122   0.30134   0.201305  0.201799  0.20254 ...
    0.153881  0.151164  0.153881  0.102505  0.100282  0.101517  0.051376  0.050882 ...
    0.050141  0.30875   0.30875   0.30381   0.203034  0.203034  0.202787  0.152646 ...
    0.152893  0.15314   0.101023  0.101517  0.101023  0.050141  0.051376  0.050635 ...
    0.30628   0.31369   0.30875   0.20254   0.203528  0.20254   0.152893  0.154128 ...
    0.151658  0.102505  0.101023  0.10127   0.050388  0.050882  0.050635  0.31369 ...
    0.30875   0.31369   0.20254   0.203528  0.204763  0.152399  0.152893  0.152893 ...
    0.100776  0.100282  0.100776  0.051376  0.050882  0.050388  0.050635  0.051376 ...
    0.050635  0.30628   0.31122   0.31122   0.202293  0.203281  0.202293  0.152646 ...
    0.153634  0.152152  0.100035  0.100529  0.100529  0.051129  0.050635  0.050388 ];

% ---- Dataset 2: rod-bundle test log, 8-11 Dec 2026 ----------------------------
% Source: Rod_Bundle_Test_Log_Dec2026.xlsx, 'Test log' tab. One point per
% five-test group (each Test No. range = 5 repeats of one condition): 129 groups.
% jg = 0.00247*Qg and jf = 0.00247*Qf (Q in L/min), the sheet's own conversion.
% '(recomputed)': rows 47-49 had no jf/jg in the sheet, and rows 68-75 and
% 78-90 had hard-coded jf/jg that do not match their Qf/Qg; all values below
% come from Qf and Qg, which reproduce the 'Test matrix' tab exactly.
% On 10 Dec the 400 L/min runs fell to ~390 L/min in the last 20 s of each
% 100 s test (jg about 0.5% lower on average); the set value is used here.
%      jg [m/s] jf [m/s]    date    tests           Qg [L/min]  Qf [L/min]  sheet row
dec2026 = [
    0.8991  0.1013   %  8 Dec  tests 1-5      Qg   364  Qf    41  [row 2]
    0.8003  0.1003   %  8 Dec  tests 6-10     Qg   324  Qf  40.6  [row 3]
    0.6496  0.0990   %  8 Dec  tests 11-15    Qg   263  Qf  40.1  [row 4]
    0.8991  0.0995   %  8 Dec  tests 16-20    Qg   364  Qf  40.3  [row 5]
    0.8003  0.1000   %  8 Dec  tests 21-25    Qg   324  Qf  40.5  [row 6]
    0.6496  0.0995   %  8 Dec  tests 26-30    Qg   263  Qf  40.3  [row 7]
    0.8991  0.0995   %  8 Dec  tests 31-35    Qg   364  Qf  40.3  [row 8]
    0.8003  0.1000   %  8 Dec  tests 36-40    Qg   324  Qf  40.5  [row 9]
    0.6496  0.0993   %  8 Dec  tests 41-45    Qg   263  Qf  40.2  [row 10]
    0.8991  0.2003   %  8 Dec  tests 46-50    Qg   364  Qf  81.1  [row 11]
    0.8003  0.1993   %  8 Dec  tests 51-55    Qg   324  Qf  80.7  [row 12]
    0.6496  0.2003   %  8 Dec  tests 56-60    Qg   263  Qf  81.1  [row 13]
    0.8991  0.2003   %  8 Dec  tests 61-65    Qg   364  Qf  81.1  [row 14]
    0.8003  0.1996   %  8 Dec  tests 66-70    Qg   324  Qf  80.8  [row 15]
    0.6496  0.2001   %  8 Dec  tests 71-75    Qg   263  Qf    81  [row 16]
    0.8991  0.1996   %  8 Dec  tests 76-80    Qg   364  Qf  80.8  [row 17]
    0.8003  0.1993   %  8 Dec  tests 81-85    Qg   324  Qf  80.7  [row 18]
    0.6496  0.2006   %  8 Dec  tests 86-90    Qg   263  Qf  81.2  [row 19]
    0.8991  0.2989   %  8 Dec  tests 91-95    Qg   364  Qf   121  [row 20]
    0.8003  0.2991   %  8 Dec  tests 96-100   Qg   324  Qf 121.1  [row 21]
    0.6496  0.3001   %  8 Dec  tests 101-105  Qg   263  Qf 121.5  [row 22]
    0.8991  0.3006   %  8 Dec  tests 106-110  Qg   364  Qf 121.7  [row 23]
    0.8003  0.3004   %  8 Dec  tests 111-115  Qg   324  Qf 121.6  [row 24]
    0.6496  0.3006   %  8 Dec  tests 116-120  Qg   263  Qf 121.7  [row 25]
    0.8991  0.3006   %  8 Dec  tests 121-125  Qg   364  Qf 121.7  [row 26]
    0.8003  0.2996   %  8 Dec  tests 126-130  Qg   324  Qf 121.3  [row 27]
    0.6496  0.2996   %  8 Dec  tests 131-135  Qg   263  Qf 121.3  [row 28]
    0.8991  0.3977   %  8 Dec  tests 136-140  Qg   364  Qf   161  [row 29]
    0.8003  0.3999   %  8 Dec  tests 141-145  Qg   324  Qf 161.9  [row 30]
    0.6496  0.4004   %  8 Dec  tests 146-150  Qg   263  Qf 162.1  [row 31]
    0.8991  0.3992   %  9 Dec  tests 1-5      Qg   364  Qf 161.6  [row 34]
    0.8003  0.4001   %  9 Dec  tests 6-10     Qg   324  Qf   162  [row 35]
    0.6496  0.3996   %  9 Dec  tests 11-15    Qg   263  Qf 161.8  [row 36]
    0.8991  0.4004   %  9 Dec  tests 16-20    Qg   364  Qf 162.1  [row 37]
    0.8003  0.3996   %  9 Dec  tests 21-25    Qg   324  Qf 161.8  [row 38]
    0.6496  0.4024   %  9 Dec  tests 26-30    Qg   263  Qf 162.9  [row 39]
    0.8991  0.4011   %  9 Dec  tests 31-35    Qg   364  Qf 162.4  [row 40]
    0.8003  0.4004   %  9 Dec  tests 36-40    Qg   324  Qf 162.1  [row 41]
    0.6496  0.4006   %  9 Dec  tests 41-45    Qg   263  Qf 162.2  [row 42]
    0.8991  0.4001   %  9 Dec  tests 46-50    Qg   364  Qf   162  [row 43]
    0.8003  0.4004   %  9 Dec  tests 51-55    Qg   324  Qf 162.1  [row 44]
    0.6496  0.4001   %  9 Dec  tests 56-60    Qg   263  Qf   162  [row 45]
    0.8991  0.4011   %  9 Dec  tests 61-65    Qg   364  Qf 162.4  [row 46]
    0.8003  0.3994   %  9 Dec  tests 66-70    Qg   324  Qf 161.7  [row 47]  (recomputed)
    0.6496  0.3996   %  9 Dec  tests 71-75    Qg   263  Qf 161.8  [row 48]  (recomputed)
    0.8991  0.3013   %  9 Dec  tests 76-80    Qg   364  Qf   122  [row 49]  (recomputed)
    0.8003  0.3016   %  9 Dec  tests 81-85    Qg   324  Qf 122.1  [row 50]
    0.6496  0.3018   %  9 Dec  tests 86-90    Qg   263  Qf 122.2  [row 51]
    0.8991  0.3006   %  9 Dec  tests 91-95    Qg   364  Qf 121.7  [row 52]
    0.8003  0.3004   %  9 Dec  tests 96-100   Qg   324  Qf 121.6  [row 53]
    0.6496  0.3001   %  9 Dec  tests 101-105  Qg   263  Qf 121.5  [row 54]
    0.8991  0.3001   %  9 Dec  tests 106-110  Qg   364  Qf 121.5  [row 55]
    0.8003  0.3004   %  9 Dec  tests 111-115  Qg   324  Qf 121.6  [row 56]
    0.6496  0.3001   %  9 Dec  tests 116-120  Qg   263  Qf 121.5  [row 57]
    0.8991  0.2008   %  9 Dec  tests 121-125  Qg   364  Qf  81.3  [row 58]
    0.8003  0.2006   %  9 Dec  tests 126-130  Qg   324  Qf  81.2  [row 59]
    0.6496  0.2006   %  9 Dec  tests 131-135  Qg   263  Qf  81.2  [row 60]
    0.8991  0.2001   %  9 Dec  tests 136-140  Qg   364  Qf    81  [row 61]
    0.8003  0.2011   %  9 Dec  tests 141-145  Qg   324  Qf  81.4  [row 62]
    0.6496  0.1991   %  9 Dec  tests 146-150  Qg   263  Qf  80.6  [row 63]
    0.8991  0.1998   %  9 Dec  tests 151-155  Qg   364  Qf  80.9  [row 64]
    0.8003  0.2006   %  9 Dec  tests 156-160  Qg   324  Qf  81.2  [row 65]
    0.6496  0.2003   %  9 Dec  tests 161-165  Qg   263  Qf  81.1  [row 66]
    0.8991  0.0998   %  9 Dec  tests 166-170  Qg   364  Qf  40.4  [row 67]
    0.8003  0.0995   %  9 Dec  tests 171-175  Qg   324  Qf  40.3  [row 68]  (recomputed)
    0.6496  0.0998   %  9 Dec  tests 176-180  Qg   263  Qf  40.4  [row 69]  (recomputed)
    0.8991  0.0998   %  9 Dec  tests 181-185  Qg   364  Qf  40.4  [row 70]  (recomputed)
    0.8003  0.0998   %  9 Dec  tests 186-190  Qg   324  Qf  40.4  [row 71]  (recomputed)
    0.6496  0.0995   %  9 Dec  tests 191-195  Qg   263  Qf  40.3  [row 72]  (recomputed)
    0.8991  0.1000   %  9 Dec  tests 196-200  Qg   364  Qf  40.5  [row 73]  (recomputed)
    0.8003  0.0998   %  9 Dec  tests 201-205  Qg   324  Qf  40.4  [row 74]  (recomputed)
    0.6496  0.0993   %  9 Dec  tests 206-210  Qg   263  Qf  40.2  [row 75]  (recomputed)
    0.9880  0.0993   % 10 Dec  tests 1-5      Qg   400  Qf  40.2  [row 78]  (recomputed)
    0.8003  0.1003   % 10 Dec  tests 6-10     Qg   324  Qf  40.6  [row 79]  (recomputed)
    0.4989  0.0990   % 10 Dec  tests 11-15    Qg   202  Qf  40.1  [row 80]  (recomputed)
    0.2023  0.1003   % 10 Dec  tests 16-20    Qg  81.9  Qf  40.6  [row 81]  (recomputed)
    0.0501  0.1000   % 10 Dec  tests 21-25    Qg  20.3  Qf  40.5  [row 82]  (recomputed)
    0.9880  0.0993   % 10 Dec  tests 26-30    Qg   400  Qf  40.2  [row 83]  (recomputed)
    0.8003  0.1000   % 10 Dec  tests 31-35    Qg   324  Qf  40.5  [row 84]  (recomputed)
    0.4989  0.0998   % 10 Dec  tests 36-40    Qg   202  Qf  40.4  [row 85]  (recomputed)
    0.2023  0.1015   % 10 Dec  tests 41-45    Qg  81.9  Qf  41.1  [row 86]  (recomputed)
    0.0501  0.0995   % 10 Dec  tests 46-50    Qg  20.3  Qf  40.3  [row 87]  (recomputed)
    0.9880  0.1988   % 10 Dec  tests 51-55    Qg   400  Qf  80.5  [row 88]  (recomputed)
    0.8003  0.2006   % 10 Dec  tests 56-60    Qg   324  Qf  81.2  [row 89]  (recomputed)
    0.4989  0.2006   % 10 Dec  tests 61-65    Qg   202  Qf  81.2  [row 90]  (recomputed)
    0.2023  0.2001   % 10 Dec  tests 66-70    Qg  81.9  Qf    81  [row 91]
    0.0501  0.2003   % 10 Dec  tests 71-75    Qg  20.3  Qf  81.1  [row 92]
    0.9880  0.1983   % 10 Dec  tests 76-80    Qg   400  Qf  80.3  [row 93]
    0.8003  0.2006   % 10 Dec  tests 81-85    Qg   324  Qf  81.2  [row 94]
    0.4989  0.2006   % 10 Dec  tests 86-90    Qg   202  Qf  81.2  [row 95]
    0.2023  0.2006   % 10 Dec  tests 91-95    Qg  81.9  Qf  81.2  [row 96]
    0.0501  0.1996   % 10 Dec  tests 96-100   Qg  20.3  Qf  80.8  [row 97]
    0.9880  0.2989   % 10 Dec  tests 101-105  Qg   400  Qf   121  [row 98]
    0.8003  0.3006   % 10 Dec  tests 106-110  Qg   324  Qf 121.7  [row 99]
    0.4989  0.3008   % 10 Dec  tests 111-115  Qg   202  Qf 121.8  [row 100]
    0.2023  0.3006   % 10 Dec  tests 116-120  Qg  81.9  Qf 121.7  [row 101]
    0.0501  0.2999   % 10 Dec  tests 121-125  Qg  20.3  Qf 121.4  [row 102]
    0.9880  0.3004   % 10 Dec  tests 126-130  Qg   400  Qf 121.6  [row 103]
    0.8003  0.3001   % 10 Dec  tests 131-135  Qg   324  Qf 121.5  [row 104]
    0.4989  0.3011   % 10 Dec  tests 136-140  Qg   202  Qf 121.9  [row 105]
    0.2023  0.3001   % 10 Dec  tests 141-145  Qg  81.9  Qf 121.5  [row 106]
    0.0501  0.2999   % 10 Dec  tests 146-150  Qg  20.3  Qf 121.4  [row 107]
    0.9880  0.4001   % 10 Dec  tests 151-155  Qg   400  Qf   162  [row 108]
    0.8003  0.4006   % 10 Dec  tests 156-160  Qg   324  Qf 162.2  [row 109]
    0.4989  0.4009   % 10 Dec  tests 161-165  Qg   202  Qf 162.3  [row 110]
    0.2023  0.4004   % 10 Dec  tests 166-170  Qg  81.9  Qf 162.1  [row 111]
    0.0501  0.3996   % 10 Dec  tests 171-175  Qg  20.3  Qf 161.8  [row 112]
    0.9880  0.4006   % 10 Dec  tests 176-180  Qg   400  Qf 162.2  [row 113]
    0.8003  0.4011   % 10 Dec  tests 181-185  Qg   324  Qf 162.4  [row 114]
    0.4989  0.3996   % 10 Dec  tests 186-190  Qg   202  Qf 161.8  [row 115]
    0.2023  0.3999   % 10 Dec  tests 191-195  Qg  81.9  Qf 161.9  [row 116]
    0.0501  0.4004   % 10 Dec  tests 196-200  Qg  20.3  Qf 162.1  [row 117]
    0.9880  0.3996   % 11 Dec  tests 1-5      Qg   400  Qf 161.8  [row 120]
    0.9880  0.3996   % 11 Dec  tests 6-10     Qg   400  Qf 161.8  [row 121]
    0.9880  0.3001   % 11 Dec  tests 11-15    Qg   400  Qf 121.5  [row 122]
    0.9880  0.3001   % 11 Dec  tests 16-20    Qg   400  Qf 121.5  [row 123]
    0.9880  0.2003   % 11 Dec  tests 21-25    Qg   400  Qf  81.1  [row 124]
    0.9880  0.2006   % 11 Dec  tests 26-30    Qg   400  Qf  81.2  [row 125]
    0.9880  0.1000   % 11 Dec  tests 31-35    Qg   400  Qf  40.5  [row 126]
    0.9880  0.1000   % 11 Dec  tests 36-40    Qg   400  Qf  40.5  [row 127]
    0.9880  0.0995   % 11 Dec  tests 41-45    Qg   400  Qf  40.3  [row 128]
    0.9880  0.0995   % 11 Dec  tests 46-50    Qg   400  Qf  40.3  [row 129]
    0.9880  0.2006   % 11 Dec  tests 51-55    Qg   400  Qf  81.2  [row 130]
    0.9880  0.2018   % 11 Dec  tests 56-60    Qg   400  Qf  81.7  [row 131]
    0.9880  0.2989   % 11 Dec  tests 61-65    Qg   400  Qf   121  [row 132]
    0.9880  0.3008   % 11 Dec  tests 66-70    Qg   400  Qf 121.8  [row 133]
    0.9880  0.4011   % 11 Dec  tests 71-75    Qg   400  Qf 162.4  [row 134]
    0.9880  0.4001   % 11 Dec  tests 76-80    Qg   400  Qf   162  [row 135]
    0.9880  0.3004   % 11 Dec  tests 81-85    Qg   400  Qf 121.6  [row 136]
    ];
in.userData(2).name   = 'Test log, 8-11 Dec 2026';
in.userData(2).marker = 's';
in.userData(2).color  = [0 0.45 0.74];
in.userData(2).size   = 6;
in.userData(2).zeroToAxis = true;
in.userData(2).jg = dec2026(:,1);
in.userData(2).jf = dec2026(:,2);
%% ======================================================================

p   = derivedParameters(in);
crv = transitionCurves(in, p);
printSummary(in, p);
plotMap(in, p, crv);


%% ======================================================================
%                              LOCAL FUNCTIONS
%  ======================================================================
function p = derivedParameters(in)
% Geometry, dimensionless groups and drift-flux constants.
    assert(in.P0 > in.D0, 'Pitch P0 must be larger than rod diameter D0.');
    Arods = in.Nrod*pi*in.D0^2/4;
    switch lower(in.casingShape)
        case 'square'
            Acas = in.Lcas^2;      Pcas = 4*in.Lcas;
            nFit = floor((in.Lcas - in.D0)/in.P0 + 1)^2;
            if in.Nrod > nFit
                warning('%d rods do not fit in a %.1f mm square casing at this pitch.', ...
                        in.Nrod, 1e3*in.Lcas);
            end
        case 'circular'
            Acas = pi*in.Lcas^2/4; Pcas = pi*in.Lcas;
        otherwise
            error('casingShape must be ''square'' or ''circular''.');
    end
    p.A     = Acas - Arods;                       % bundle flow area     [m2]
    assert(p.A > 0, 'Casing is too small for the rods.');
    p.Pw    = in.Nrod*pi*in.D0 + Pcas;            % wetted perimeter     [m]
    p.DHb   = 4*p.A/p.Pw;                         % bundle hydraulic diameter
    p.DHs   = 4*(in.P0^2 - pi*in.D0^2/4)/(pi*in.D0);   % sub-channel D_H, Eq. (25)

    p.drho  = in.rhof - in.rhog;
    p.rr    = in.rhog/in.rhof;                    % density ratio
    p.Lap   = sqrt(in.sigma/(in.g*p.drho));       % Laplace length
    p.Nmuf  = in.muf/sqrt(in.rhof*in.sigma*p.Lap);% viscous number, Eq. (13)
    p.DHstar= p.DHb/p.Lap;                        % Eq. (14)
    p.vs    = (in.sigma*in.g*p.drho/in.rhof^2)^0.25;   % velocity scale, Eqs. (8),(9)
    p.nuf   = in.muf/in.rhof;

    p.C0     = 1.10 - 0.1*sqrt(p.rr);             % Eq. (4)
    p.aBCB   = 0.234 + 0.066*sqrt(p.rr);          % Eq. (5)
    p.VgjPp  = poolDriftVelocity(p);              % Eqs. (11),(12)

    % Finely dispersed bubbly flow: critical dissipation rate, Eqs. (18)-(22)
    p.Dmax   = 4*sqrt(2*in.sigma/(in.g*p.drho))*p.Nmuf^(1/3);          % Eq. (21)
    p.epsCrit= (in.NWecrit*in.sigma/(2*in.rhof*p.Dmax^(5/3)))^1.5;     % Eqs. (18),(19)

    % Churn -> annular
    p.Krev   = sqrt(3*p.drho*in.g*p.DHs/(2*in.rhog));                  % Eq. (33)
    p.jgEnt  = (p.drho*in.g*in.sigma/in.rhog^2)^0.25*p.Nmuf^(-0.2);    % Eq. (34)
    p.DHminEnt = p.Lap*p.Nmuf^(-0.4)/((1 - 0.11*p.C0)/p.C0)^2;         % Eq. (35)
end

function V = poolDriftVelocity(p)
% Non-dimensional drift velocity for pool (large-diameter) conditions,
% Kataoka-Ishii (1987), Eqs. (11)-(12) of the paper.
    if p.DHstar <= 30
        V = 0.0019*p.DHstar^0.809*p.rr^(-0.157)*p.Nmuf^(-0.562);
    elseif p.Nmuf <= 2.25e-3
        V = 0.030*p.rr^(-0.157)*p.Nmuf^(-0.562);
    else
        V = 0.92*p.rr^(-0.157);
    end
end

function Vgj = driftVelocity(alpha, jg, p)
% Ozaki-Hibiki drift velocity <<v_gj>> [m/s], Eqs. (7)-(10).
    jgp = jg/p.vs;
    w   = exp(-1.39*jgp);
    VB  = sqrt(2)*(1 - alpha).^1.75;
    Vgj = p.vs*(VB.*w + p.VgjPp.*(1 - w));
end

function a = driftFluxVoid(jg, jf, p)
% Area-averaged void fraction from the drift-flux model, Eq. (6).
    a = 0.5*ones(size(jg));
    for k = 1:100
        aNew = jg./(p.C0*(jg + jf) + driftVelocity(a, jg, p));
        if max(abs(aNew - a)) < 1e-10, a = aNew; break; end
        a = 0.5*(a + aNew);
    end
end

function jf = linearTransition(alpha, jg, p)
% <jf> at a transition defined by a fixed void fraction (Eqs. 15, 17, 23).
    jf = (1./(alpha*p.C0) - 1).*jg - driftVelocity(alpha, jg, p)/p.C0;
end

function eps = dissipationRate(jg, jf, in, p)
% Energy dissipation rate per unit mass, Eq. (20). The wall-friction
% pressure gradient is -(dp/dz)_F = f/D_H * rho_m j^2/2 with a Blasius
% (turbulent) or 64/Re (laminar) friction factor based on the bundle D_H,
% so (j/rho_m)(-dp/dz)_F = f j^3/(2 D_H).
    j   = jg + jf;
    Re  = in.rhof*j*p.DHb/in.muf;
    f   = 0.316*Re.^(-0.25);
    f(Re < 2300) = 64./Re(Re < 2300);
    w   = exp(-in.cEps*Re);
    eps = in.g*jg.*w + f.*j.^3/(2*p.DHb).*(1 - w);
end

function jf = finelyDispersedJf(jg, in, p)
% <jf> on the critical Weber number boundary, Eq. (22), for each <jg>.
    jf = nan(size(jg));
    for i = 1:numel(jg)
        g  = @(lj) log(dissipationRate(jg(i), 10.^lj, in, p)/p.epsCrit);
        lo = -8; hi = 3;
        if g(lo) >= 0 || g(hi) <= 0, continue; end
        jf(i) = 10^fzero(g, [lo hi]);
    end
end

function jg = capTurbulentChurnJg(jf, in, p)
% <jg> on the cap turbulent -> churn boundary, Eq. (24) + drift-flux model.
    jg  = nan(size(jf));
    lg  = linspace(-4, 3, 300);
    for i = 1:numel(jf)
        F  = @(l) ctcResidual(10.^l, jf(i), in, p);
        Fv = F(lg);
        k  = find(Fv(1:end-1) < 0 & Fv(2:end) >= 0, 1);   % first crossing
        if isempty(k), continue; end
        jg(i) = 10^fzero(F, lg([k k+1]));
    end
end

function r = ctcResidual(jg, jf, in, p)
    a   = driftFluxVoid(jg, jf, p);
    j   = jg + jf;
    Vgj = driftVelocity(a, jg, p);
    D   = p.DHs;
    den = j + in.coefCTC*sqrt(p.drho*in.g*D/in.rhof) ...
              *(p.drho*in.g*D^3/(in.rhof*p.nuf^2))^(1/18);
    aCrit = 1 - 0.813*(((p.C0 - 1)*j + Vgj)./den).^0.75;
    r = a - aCrit;
end

function [jg, jgRev] = annularJg(jf, jgCTC, in, p)
% <jg> on the churn -> annular boundary, constructed as in Fig. 6:
%   jg_A = max( jg_rev , min(jg_CT-C , jg_ent) )
% i.e. the flow-reversal line, Eq. (33), at low <jf>; above its intersection
% with the CT -> C curve, the CT -> C curve up to the entrainment line,
% Eq. (34), and then the entrainment line.
    jgRev = nan(size(jf));
    lg = linspace(-3, log10(5*p.jgEnt), 300);
    for i = 1:numel(jf)
        F  = @(l) 10.^l - p.Krev*(driftFluxVoid(10.^l, jf(i), p) - in.alphaRev);
        Fv = F(lg);
        k  = find(Fv(1:end-1) < 0 & Fv(2:end) >= 0, 1, 'last'); % upper root
        if ~isempty(k), jgRev(i) = 10^fzero(F, lg([k k+1])); end
    end
    jgC = jgCTC;  jgC(~isfinite(jgC)) = Inf;
    jg  = max(jgRev, min(jgC, p.jgEnt));    % max() ignores NaN in jgRev
end

function crv = transitionCurves(in, p)
    jgv = logspace(log10(in.jgRange(1)), log10(in.jgRange(2)), in.nPts);
    jfv = logspace(log10(in.jfRange(1)), log10(in.jfRange(2)), in.nPts);

    % Cap turbulent -> churn, then churn -> annular (used to clip the others)
    jgC = capTurbulentChurnJg(jfv, in, p);
    jgA = annularJg(jfv, jgC, in, p);
    crv.A = [jgA(:) jfv(:)];
    jgAof = @(jf) 10.^interp1(log10(jfv), log10(jgA), log10(jf), 'linear', 'extrap');

    % Finely dispersed bubbly: Weber-number curve and alpha_FD = 0.52 line
    jfF  = finelyDispersedJf(jgv, in, p);
    jfFD = linearTransition(in.alphaFD, jgv, p);
    d    = log10(jfF) - log10(max(jfFD, realmin));
    kx   = find(d(1:end-1) > 0 & d(2:end) <= 0, 1);
    if isempty(kx), jgX = in.jgRange(2); else
        t = d(kx)/(d(kx) - d(kx+1));
        jgX = 10^(log10(jgv(kx)) + t*(log10(jgv(kx+1)) - log10(jgv(kx))));
    end
    jfX  = linearTransition(in.alphaFD, jgX, p);
    sel  = jgv < jgX & isfinite(jfF);
    crv.F = [jgv(sel)' jfF(sel)'; jgX jfX];
    jgFD  = [jgX jgv(jgv > jgX)];
    jfFDc = linearTransition(in.alphaFD, jgFD, p);
    crv.FD = clipCurve(jgFD, jfFDc, log10(jgFD) - log10(jgAof(jfFDc)));

    % Upper limit of bubbly / cap bubbly lines = Weber-number curve
    fCurve = @(jg) 10.^interp1(log10(crv.F(:,1)), log10(crv.F(:,2)), ...
                               log10(jg), 'linear', -Inf); % excluded beyond F
    lim = @(jg, jf) log10(jf) - log10(fCurve(jg));

    jfB  = linearTransition(p.aBCB, jgv, p);        % Eq. (15) corrected
    crv.BCB  = clipCurve(jgv, jfB, lim(jgv, jfB));
    jfCB = linearTransition(in.alphaCBCT, jgv, p);  % Eq. (17)
    crv.CBCT = clipCurve(jgv, jfCB, lim(jgv, jfCB));

    % Cap turbulent -> churn, clipped at the annular boundary
    crv.CTC = clipCurve(jgC, jfv, log10(jgC) - log10(jgA));

    % Unclipped curves, used by formatDataPoints.m to classify data points
    crv.raw = struct('jgv', jgv, 'jfv', jfv, 'jfF', jfF, 'jfFD', jfFD, ...
                     'jgX', jgX, 'jfB', jfB, 'jfCB', jfCB, 'jgC', jgC, 'jgA', jgA);
end

function xy = clipCurve(x, y, d)
% Keep the part of curve (x,y) where d <= 0 (and y > 0); the end points are
% interpolated (in log space) onto the limiting curve. Gaps become NaN.
    x = x(:); y = y(:); d = d(:);
    ok = isfinite(x) & isfinite(y) & y > 0 & isfinite(d);
    d(~ok) = NaN;
    lx = log10(x); ly = log10(max(y, realmin));
    xy = zeros(0, 2);
    for i = 1:numel(x)
        if ok(i) && d(i) <= 0, xy(end+1, :) = [x(i) y(i)]; end %#ok<AGROW>
        if i < numel(x) && ok(i) && ok(i+1) && sign(d(i)) ~= sign(d(i+1)) ...
                && d(i) ~= 0 && d(i+1) ~= 0
            t = d(i)/(d(i) - d(i+1));
            xy(end+1, :) = 10.^[lx(i) + t*(lx(i+1)-lx(i)), ...
                                ly(i) + t*(ly(i+1)-ly(i))];       %#ok<AGROW>
            if d(i) <= 0, xy(end+1, :) = [NaN NaN]; end          %#ok<AGROW>
        elseif i < numel(x) && ok(i) && ~ok(i+1)
            xy(end+1, :) = [NaN NaN];                              %#ok<AGROW>
        end
    end
end

function printSummary(in, p)
    fprintf('--- Rod bundle: %d rods, D0 = %.2f mm, P0 = %.2f mm (P0/D0 = %.3f)\n', ...
            in.Nrod, 1e3*in.D0, 1e3*in.P0, in.P0/in.D0);
    fprintf('    Casing: %s, %.1f mm\n', in.casingShape, 1e3*in.Lcas);
    fprintf('    Flow area          A     = %.4e m2\n', p.A);
    fprintf('    Bundle D_H         D_H   = %.2f mm (D_H* = %.2f)\n', 1e3*p.DHb, p.DHstar);
    fprintf('    Sub-channel D_H    Eq.25 = %.2f mm\n', 1e3*p.DHs);
    fprintf('--- Drift-flux: C0 = %.4f, N_muf = %.3e, V+gj,P = %.3f\n', p.C0, p.Nmuf, p.VgjPp);
    fprintf('    <alpha_B-CB> = %.4f (Eq. 5)\n', p.aBCB);
    fprintf('    D_max = %.2f mm, critical epsilon = %.3f W/kg (Eq. 22)\n', 1e3*p.Dmax, p.epsCrit);
    fprintf('    Entrainment <jg> = %.2f m/s (Eq. 34)\n', p.jgEnt);
    if p.DHs <= p.DHminEnt
        fprintf(['    Note: D_H = %.2f mm <= %.2f mm, so Eq. (35) is not satisfied\n' ...
                 '    (Eq. (34) is still drawn, as in the paper''s figures).\n'], ...
                 1e3*p.DHs, 1e3*p.DHminEnt);
    end
    if in.P0/in.D0 < 1.31 || in.P0/in.D0 > 1.50
        fprintf('    Note: P0/D0 is outside the range validated in the paper (1.31-1.50).\n');
    end
end

function plotMap(in, p, crv)
    figure('Color', 'w', 'Position', [100 100 560 560]);
    ax = axes('Tag', 'regimeMap'); hold(ax, 'on'); box(ax, 'on');
    set(ax, 'XScale', 'log', 'YScale', 'log', 'FontName', 'Times New Roman', ...
        'FontSize', 13, 'TickDir', 'in', 'XMinorTick', 'on', 'YMinorTick', 'on', ...
        'LineWidth', 1);
    xlim(ax, in.jgRange); ylim(ax, in.jfRange);

    lw = 1.2;
    plot(ax, crv.BCB(:,1),  crv.BCB(:,2),  'k-', 'LineWidth', lw);
    plot(ax, crv.CBCT(:,1), crv.CBCT(:,2), 'k-', 'LineWidth', lw);
    plot(ax, crv.F(:,1),    crv.F(:,2),    'k-', 'LineWidth', lw);
    plot(ax, crv.FD(:,1),   crv.FD(:,2),   'k-', 'LineWidth', lw);
    plot(ax, crv.CTC(:,1),  crv.CTC(:,2),  'k-', 'LineWidth', lw);
    plot(ax, crv.A(:,1),    crv.A(:,2),    'k-', 'LineWidth', lw);

    if ~isempty(in.dataFile), plotData(ax, in.dataFile); end
    hUser = gobjects(0);
    if isfield(in, 'userData') && ~isempty(in.userData)
        for k = 1:numel(in.userData)
            hUser(k) = plotUserData(ax, in, in.userData(k));
        end
    end

    xlabel(ax, 'Superficial Gas Velocity, \langle{\itj_g}\rangle [m/s]');
    ylabel(ax, 'Superficial liquid Velocity, \langle{\itj_f}\rangle [m/s]');

    txt = [in.legendText, ...
           {sprintf('%s system, %d Rods, {\\itP}=%.3g MPa', in.fluidName, in.Nrod, in.P/1e6), ...
            sprintf('{\\itP}_0=%.3g mm, {\\itD}_0=%.3g mm', 1e3*in.P0, 1e3*in.D0)}];
    h = text(ax, 1, 1, txt, 'VerticalAlignment', 'top', ...
         'FontName', 'Times New Roman', 'FontSize', 10, 'BackgroundColor', 'w', ...
         'EdgeColor', 'k');
    set(h, 'Units', 'normalized', 'Position', [0.03 0.97 0]);

    if in.showLabels, regimeLabels(ax, in, crv); end
    if ~isempty(hUser)
        legend(hUser, {in.userData.name}, 'Location', 'southeast', ...
               'FontName', 'Times New Roman', 'FontSize', 10);
    end
end

function h = plotUserData(ax, in, d)
% Plot a user dataset (vectors d.jg, d.jf of equal length) on the map.
    jg = d.jg(:); jf = d.jf(:);
    assert(numel(jg) == numel(jf), 'userData.jg and userData.jf must have the same length.');
    bad = jg <= 0 | jf <= 0;
    if any(bad)
        if d.zeroToAxis
            jg(jg <= 0) = in.jgRange(1);
            jf(jf <= 0) = in.jfRange(1);
            fprintf('    %d data point(s) with zero velocity drawn on the axis limit.\n', nnz(bad));
        else
            jg(bad) = []; jf(bad) = [];
            fprintf('    %d data point(s) with zero velocity not shown (log axes).\n', nnz(bad));
        end
    end
    h = plot(ax, jg, jf, d.marker, 'MarkerEdgeColor', d.color, ...
             'MarkerFaceColor', 'none', 'MarkerSize', d.size, 'LineWidth', 1, ...
             'Clipping', 'off', 'Tag', 'userData');
end

function regimeLabels(ax, in, crv)
% Place the regime labels between neighbouring curves (geometric means).
    at = @(c, jf) xAt(c, jf);
    lab = @(x, y, s) text(ax, x, y, s, 'FontName', 'Times New Roman', ...
        'FontSize', 13, 'HorizontalAlignment', 'center');
    yB = 1.0;
    lab(sqrt(in.jgRange(1)*at(crv.BCB, yB)), yB, 'B');
    yCB = 0.35;  lab(sqrt(at(crv.BCB, yCB)*at(crv.CBCT, yCB)), yCB, 'CB');
    yCT = 0.25;  lab(sqrt(at(crv.CBCT, yCT)*at(crv.CTC, yCT)), yCT, 'CT');
    yC  = 0.05;  lab(sqrt(at(crv.CTC, yC)*at(crv.A, yC)), yC, 'C');
    yA  = 0.1;   lab(sqrt(at(crv.A, yA)*in.jgRange(2)), yA, 'A');
    xF  = crv.F(end,1)/2;
    yF  = interp1(log10(crv.F(:,1)), log10(crv.F(:,2)), log10(xF));
    lab(xF, 1.6*10^yF, 'F');
end

function x = xAt(c, y)
% x-coordinate of curve c (N-by-2, may contain NaN) at height y.
    c = c(all(isfinite(c), 2), :);
    [ly, iu] = unique(log10(c(:,2)));
    x = 10^interp1(ly, log10(c(iu,1)), log10(y), 'linear', 'extrap');
end

function plotData(ax, file)
% Overlay measured data: columns jg, jf, regime code (1 B, 2 S/CB, 3 C, 4 A).
    D = readmatrix(file);
    sty = {{'s', 'k', 'none'}, {'d', 'b', 'b'}, {'^', 'g', 'none'}, {'o', 'r', 'r'}};
    for k = 1:4
        s = D(:,3) == k;
        if any(s)
            plot(ax, D(s,1), D(s,2), sty{k}{1}, 'MarkerEdgeColor', sty{k}{2}, ...
                 'MarkerFaceColor', sty{k}{3}, 'MarkerSize', 5);
        end
    end
end
