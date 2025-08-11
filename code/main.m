%% demo_tx_rx.m
% Clean end-to-end TX → channel → RX for your I/Q modem.
% Works with the refactored sender.m and receiver.m from earlier.

clear; close all; clc;

%% ---- inputs -------------------------------------------------------------
xiFile = 'xI.wav';
xqFile = 'xQ.wav';

useSound = false;       % set true to listen to zI/zQ (if you want)
useDummyChannel = false; % true: dummychannel(x)  | false: channel(x)

% Modem parameters (match sender/receiver defaults unless you need to tweak)
opts.fs        = 400e3;
opts.M         = 20;
opts.f1        = 130e3;
opts.f2        = 150e3;
opts.chirpDur  = 1.0;   % seconds
opts.useChirp  = true;
opts.bpOrder   = 100;
opts.lpfOrder  = 100;
opts.lpfMargin = 0.9;

%% ---- load baseband I/Q --------------------------------------------------
assert(isfile(xiFile), "Missing file: %s", xiFile);
assert(isfile(xqFile), "Missing file: %s", xqFile);

[xI, fsI] = audioread(xiFile);
[xQ, fsQ] = audioread(xqFile);

% ensure mono and column vectors
xI = mean(xI, 2);  xQ = mean(xQ, 2);

% sanity: sample rate of sources should match the modem's baseband fs/M
% If your WAVs were recorded at the baseband rate (fs/M), this should hold.
fsBaseExpected = opts.fs / opts.M;
if fsI ~= fsQ
    error('xI and xQ have different sample rates: %g vs %g Hz', fsI, fsQ);
end
if abs(fsI - fsBaseExpected) > 1e-6
    warning(['WAV sample rate (%g Hz) != expected baseband rate (%g Hz). ' ...
             'Proceeding anyway; ensure your data matches modem settings.'], ...
             fsI, fsBaseExpected);
end

%% ---- transmit -----------------------------------------------------------
x = sender(xI, xQ, opts);     % pass options for clarity

%% ---- channel ------------------------------------------------------------
if useDummyChannel
    % Replace this with your own dummy channel if you prefer
    % y = dummychannel(x);
    error('dummychannel not defined. Set useDummyChannel=false or add it.');
else
    y = TSKS10channel(x);
end

%% ---- receive ------------------------------------------------------------
[zI, zQ, A, tau_us] = receiver(y, opts);

%% ---- align lengths for SNR (truncate to shortest) ----------------------
L = min([numel(xI), numel(zI), numel(xQ), numel(zQ)]);
xI = xI(1:L); zI = zI(1:L);
xQ = xQ(1:L); zQ = zQ(1:L);

%% ---- metrics ------------------------------------------------------------
snrI_dB = snr_db(xI, zI - xI);
snrQ_dB = snr_db(xQ, zQ - xQ);

fprintf('--- Results ---\n');
fprintf('SNR zI: %.2f dB\n', snrI_dB);
fprintf('SNR zQ: %.2f dB\n', snrQ_dB);
fprintf('Estimated amplitude A: %.4g (signed)\n', A);
fprintf('Estimated delay tau: %.3f us (%.6f s)\n', tau_us, tau_us*1e-6);

%% ---- optional: listen ---------------------------------------------------
if useSound
    try
        sound(zI, fsBaseExpected);
        pause(numel(zI)/fsBaseExpected + 0.1);
        sound(zQ, fsBaseExpected);
    catch ME
        warning('Audio playback failed: %s', ME.message);
    end
end

%% ---- helpers ------------------------------------------------------------
function val = snr_db(sig, noise)
% Numerically safe SNR in dB for column vectors (norm-based).
    sig = sig(:); noise = noise(:);
    eps2 = 1e-18;
    val = 20*log10( max(norm(sig), eps) / max(norm(noise), eps2) );
end
