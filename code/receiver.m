function [zI, zQ, A, tau_us] = receiver(y, opts)
%RECEIVER  Band-limit, acquire preamble, align, and IQ-demod a passband signal.
%
%   [zI, zQ, A, tau_us] = RECEIVER(y) uses defaults matching your script:
%       fs = 400e3 Hz, M = 20, f1 = 130e3 Hz, f2 = 150e3 Hz,
%       1 s linear chirp preamble inside [f1+10 kHz, f2-10 kHz].
%
%   [zI, zQ, A, tau_us] = RECEIVER(y, opts) overrides:
%       opts.fs         (default 400e3)
%       opts.M          (default 20)
%       opts.f1         (default 130e3)
%       opts.f2         (default 150e3)
%       opts.chirpDur   (seconds, default 1)
%       opts.useChirp   (true/false, default true)
%       opts.bpOrder    (even int, default 100)    % band-pass order
%       opts.lpfOrder   (even int, default 100)    % baseband LPF order
%       opts.lpfMargin  (0..1, default 0.9)        % LPF cutoff margin vs 1/M
%
%   Returns:
%       zI, zQ     : baseband I/Q (column vectors, decimated by M)
%       A          : signed amplitude estimate of the preamble
%       tau_us     : preamble delay estimate in microseconds
%
%   Notes:
%   - Zero-phase filtering (filtfilt) avoids group-delay bookkeeping.
%   - Amplitude A is estimated by least-squares projection y_seg onto ref.
%   - If opts.useChirp=false, the function skips acquisition and sets
%     A = NaN, tau_us = NaN, and demods the entire y.

% ---- options -------------------------------------------------------------
if nargin < 2, opts = struct(); end
fs        = getOpt(opts, 'fs',        400e3);
M         = getOpt(opts, 'M',         20);
f1        = getOpt(opts, 'f1',        130e3);
f2        = getOpt(opts, 'f2',        150e3);
chirpDur  = getOpt(opts, 'chirpDur',  1.0);
useChirp  = getOpt(opts, 'useChirp',  true);
bpOrder   = getOpt(opts, 'bpOrder',   100);
lpfOrder  = getOpt(opts, 'lpfOrder',  100);
lpfMargin = getOpt(opts, 'lpfMargin', 0.9);

assert(mod(bpOrder,2)==0 && mod(lpfOrder,2)==0, 'Filter orders must be even.');
assert(f2 > f1, 'Require f2 > f1.');

y = y(:);                          % force column
Ts = 1/fs;                         % sample period
fc = (f1 + f2)/2;                  % carrier

% ---- front-end band-pass (zero-phase) -----------------------------------
% Slightly inset the passband to avoid adjacent-band junk.
bpInset = 100;                     % Hz
Wn = [(f1+bpInset)/(fs/2), (f2-bpInset)/(fs/2)];
Wn = min(max(Wn, 0), 0.999);       % clamp to (0, 1)
bBP = fir1(bpOrder, Wn, 'bandpass');   % FIR returns only 'b'
yBP = filtfilt(bBP, 1, y);             % zero-phase; no delay

% ---- preamble acquisition (optional) ------------------------------------
A = NaN; tau_us = NaN;
idxAfterPreamble = 1;

if useChirp && chirpDur > 0
    % local reference chirp
    f0p = f1 + 10e3;  f1p = f2 - 10e3;
    tc  = (0:Ts:(chirpDur - Ts)).';
    ref = chirp(tc, f0p, chirpDur, f1p, 'linear');

    % matched filter via cross-correlation
    [c, lags] = xcorr(yBP, ref);
    [~, imax] = max(abs(c));
    k = lags(imax);                % sample delay of chirp start (can be <0)
    tau_us = (k / fs) * 1e6;       % report in microseconds

    % robust slicing for amplitude estimate
    startIdx = max(k + 1, 1);
    stopIdx  = min(startIdx + numel(ref) - 1, numel(yBP));
    seg      = yBP(startIdx:stopIdx);

    % if truncated at end, truncate ref to match seg
    refUse = ref(1:numel(seg));

    % signed least-squares amplitude (projection)
    denom = (refUse' * refUse);
    if denom > 0
        A = (refUse' * seg) / denom;
    else
        A = NaN;
    end

    % advance past the detected preamble
    idxAfterPreamble = max(startIdx + numel(refUse), 1);
end

% ---- form payload (aligned, after preamble) ------------------------------
yPL = yBP(idxAfterPreamble:end);
if isempty(yPL)
    zI = []; zQ = [];
    warning('receiver:EmptyPayload', 'No payload samples after preamble.');
    return;
end

% Optionally normalize payload by detected amplitude (if finite & nonzero)
if isfinite(A) && A ~= 0
    yPL = yPL / A;
end

% ---- IQ demodulation -----------------------------------------------------
N  = numel(yPL);
t  = (0:N-1).' * Ts;

baseI =  2 * yPL .* cos(2*pi*fc*t);
baseQ = -2 * yPL .* sin(2*pi*fc*t);

% ---- baseband low-pass (zero-phase) + decimate ---------------------------
% cutoff a bit below 1/M to preserve Nyquist after decimation
Wlpf = min(lpfMargin / M, 0.99);
bLPF = fir1(lpfOrder, Wlpf);

% zero-phase filter to avoid distortion near boundaries
baseI = filtfilt(bLPF, 1, baseI);
baseQ = filtfilt(bLPF, 1, baseQ);

% decimate by M (no extra 1/M scaling needed; mixing already used factor 2)
zI = downsample(baseI, M);
zQ = downsample(baseQ, M);

end

% ---- helper --------------------------------------------------------------
function v = getOpt(s, field, default)
    if isstruct(s) && isfield(s, field) && ~isempty(s.(field))
        v = s.(field);
    else
        v = default;
    end
end
