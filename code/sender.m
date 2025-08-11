function x = sender(xI, xQ, opts)
%SENDER Upsample, interpolate, and IQ-modulate a baseband I/Q stream.
%
%   x = SENDER(xI, xQ) uses defaults matching your original script:
%       fs = 400e3 Hz, M = 20, f1 = 130e3 Hz, f2 = 150e3 Hz,
%       plus a 1 s linear chirp preamble inside [f1+10 kHz, f2-10 kHz].
%
%   x = SENDER(xI, xQ, opts) overrides fields:
%       opts.fs           (default 400e3)
%       opts.M            (default 20)
%       opts.f1           (default 130e3)
%       opts.f2           (default 150e3)
%       opts.chirpDur     (seconds, default 1)
%       opts.useChirp     (true/false, default true)
%       opts.lpfOrder     (even integer, default 100)
%       opts.lpfMargin    (0..1, fractional margin on cutoff, default 0.9)
%
%   Inputs xI, xQ can be row or column; output x is a column vector.

% ---- options & basics ---------------------------------------------------
if nargin < 3, opts = struct(); end
fs         = getOpt(opts, 'fs',        400e3);
M          = getOpt(opts, 'M',         20);
f1         = getOpt(opts, 'f1',        130e3);
f2         = getOpt(opts, 'f2',        150e3);
chirpDur   = getOpt(opts, 'chirpDur',  1.0);
useChirp   = getOpt(opts, 'useChirp',  true);
lpfOrder   = getOpt(opts, 'lpfOrder',  100);
lpfMargin  = getOpt(opts, 'lpfMargin', 0.9);

assert(mod(lpfOrder,2)==0, 'lpfOrder must be even.');
assert(f2 > f1, 'Require f2 > f1.');

Ts  = 1/fs;
fc  = (f1 + f2) / 2;

% force columns
xI = xI(:);
xQ = xQ(:);

% ---- interpolation (upsample + LPF with gain compensation) --------------
% Normalized cutoff for interpolation after upsampling by M. Keep a margin
% to suppress images.
Wn = min(lpfMargin/M, 0.99);

b = fir1(lpfOrder, Wn);  % FIR low-pass
a = 1;

% Standard L-rate interpolator: scale filter by M to preserve amplitude
bInterp = M * b;
gd = lpfOrder/2;  % group delay in samples

xIu = upsample(xI, M);
xQu = upsample(xQ, M);

xIu = filter(bInterp, a, [xIu; zeros(gd,1)]);
xQu = filter(bInterp, a, [xQu; zeros(gd,1)]);

% remove filter delay
xIu = xIu(gd+1:end);
xQu = xQu(gd+1:end);

% ---- carrier mixing ------------------------------------------------------
N  = length(xIu);
t  = (0:N-1).' * Ts;

x  = xIu .* cos(2*pi*fc*t) - xQu .* sin(2*pi*fc*t);

% ---- optional preamble chirp --------------------------------------------
if useChirp && chirpDur > 0
    f0p = f1 + 10e3;     % start a bit inside the band
    f1p = f2 - 10e3;     % end a bit inside the band
    tc  = (0:Ts:(chirpDur - Ts)).';
    sender_chirp = chirp(tc, f0p, chirpDur, f1p, 'linear);
    x = [sender_chirp; x];
end

end

% ---- helper --------------------------------------------------------------
function v = getOpt(s, field, default)
    if isfield(s, field) && ~isempty(s.(field))
        v = s.(field);
    else
        v = default;
    end
end
