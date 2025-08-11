%% upsample_filter_modulate_demo.m
% Demo: I tids- och frekvensdomän för uppsampling, LP-filtrering, och AM-modulation.
% - Rätt FIR-användning (fir1 returnerar bara b; a = 1)
% - Tydliga axlar/titlar/legender
% - Spektrum med fftshift (centren vid 0 Hz)
% - Fördröjningskompensation visas och förklaras
% - Robust inläsning och formatering (kolonnvektorer)

clear; close all; clc;

%% ---- Läs signal ---------------------------------------------------------
file = "x.wav";
assert(isfile(file), "Saknar filen %s", file);
[x, fs] = audioread(file);
x = mean(x, 2);                 % mono om n-kanaler
x = x(:);                       % kolonn
L  = length(x);
Ts = 1/fs;
t  = (0:L-1).' * Ts;

%% ---- Tidsdomän ----------------------------------------------------------
figure('Name','Tid - original'); 
plot(t, x); grid on;
xlabel('Tid [s]'); ylabel('Amplitud'); title('Originalsignal x(t)');

%% ---- Frekvensdomän (centrerat) -----------------------------------------
[f, X] = spec_cplx(x, fs);
figure('Name','Frekvens - original');
plot(f, abs(X)); grid on;
xlabel('Frekvens [Hz]'); ylabel('|X(f)|');
title('Spektrum (centrerat)');

%% ---- Uppsampling --------------------------------------------------------
M  = 5;                          % uppsamlingsfaktor
x2 = upsample(x, M);             % infogar M-1 nollor mellan sampel
L2 = length(x2);
fs2 = fs * M;
Ts2 = 1 / fs2;
t2  = (0:L2-1).' * Ts2;

figure('Name','Tid - uppsamplat');
plot(t2, x2, '-'); grid on;
xlabel('Tid [s]'); ylabel('Amplitud'); title('x uppsamplad (nollinlagd)');

figure('Name','Tid - jämförelse x vs x2');
plot(t2, x2, '-',  t, x, 'x'); grid on;
xlabel('Tid [s]'); ylabel('Amplitud');
legend('x2 (uppsamplad)','x (ursprunglig)','Location','best');
title('Hur förhåller sig x och x2? (vart M:te sampel = original)');

[f2, X2] = spec_cplx(x2, fs2);
figure('Name','Frekvens - uppsamplat');
plot(f2, abs(X2)); grid on;
xlabel('Frekvens [Hz]'); ylabel('|X_2(f)|');
title('Spektrum efter uppsampling (spegelband syns)');

%% ---- LP-filter (interpolator) ------------------------------------------
N  = 100;                        % jämnt ordningstal för linjär fas
F0 = 1/M;                        % normerad gränsfrekvens (fs/2 -> fs2/2)
b  = fir1(N, F0);                % FIR-koefficienter; a = 1
a  = 1;

% a) Kausal filtrering -> fördröjning N/2 sampel
y  = filter(b, a, x2);
figure('Name','Tid - filtrerat (kausalt)');
plot(t2, y); grid on;
xlabel('Tid [s]'); ylabel('Amplitud');
title('y = filter(b,1,x2) — fördröjd och trunkerad');

% b) Fördröjningskompenserad varianten (pad + klipp)
gd = N/2;                        % gruppfördröjning
y2 = filter(b, a, [x2; zeros(gd,1)]);
y2 = y2(gd+1:end);

figure('Name','Tid - filtrerat (kompenserat)');
plot(t2, y2); grid on;
xlabel('Tid [s]'); ylabel('Amplitud');
title('y2 — fördröjningskompenserad och ej trunkerad');

% Amplitud-kommentar:
% Uppsamplingen (nollinläggning) + LP-filtret sprider energin över M band.
% Det gör att amplituden sjunker ~1/M. Skalan nedan kompenserar detta.
figure('Name','Tid - jämförelse x vs M*y2');
plot(t2, M*y2, '-', t, x, 'x'); grid on;
xlabel('Tid [s]'); ylabel('Amplitud');
legend('M \cdot y2','x','Location','best');
title('Interpolerad signal jämfört med original vid ursprungliga sampel');

[f2y, Y2] = spec_cplx(y2, fs2);
figure('Name','Frekvens - filtrerat');
plot(f2y, abs(Y2)); grid on;
xlabel('Frekvens [Hz]'); ylabel('|Y_2(f)|');
title('Spektrum efter LP (endast basband kvar)');

%% ---- Modulation (AM med bärvåg) ----------------------------------------
fc = 30e3;                       % bärfrekvens
carrier = cos(2*pi*fc*t2);       % radianer/s
z2 = y2 .* carrier(:);

figure('Name','Tid - modulering');
plot(t2, z2); hold on; plot(t2, y2); hold off; grid on;
xlabel('Tid [s]'); ylabel('Amplitud');
legend('z2 = y2 · cos(2\pi f_c t)','y2','Location','best');
title('Tidsdomän: y2 vs modulerad z2');

[f2z, Z2] = spec_cplx(z2, fs2);
figure('Name','Frekvens - modulering');
plot(f2z, abs(Z2)); grid on;
xlabel('Frekvens [Hz]'); ylabel('|Z_2(f)|');
title('Spektrum efter modulering (sidband runt \pm f_c)');

%% ---- Hjälpfunktioner ----------------------------------------------------
function [f, X] = spec_cplx(x, fs)
%SPEC_CPLX  Centrerat spektrum och frekvensaxel för godtycklig vektor.
    x = x(:);
    N = length(x);
    % valfri nollfyllnad (kommentera in om du vill ha tätare frekvensaxel)
    % Nfft = 2^nextpow2(N);
    Nfft = N;
    X = fftshift(fft(x, Nfft));
    f = fs * ((-Nfft/2):(Nfft/2-1))' / Nfft;
end
