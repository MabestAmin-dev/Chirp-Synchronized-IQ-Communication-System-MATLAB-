function y = dummychannel(x, A, n, k)
%
%   y = DUMMYCHANNEL(x) 
%       returns x unchanged.
%
%   y = DUMMYCHANNEL(x, A) 
%       scales x by amplitude A.
%
%   y = DUMMYCHANNEL(x, A, n) 
%       scales x by A and delays it by n samples (pads with leading zeros).
%
%   y = DUMMYCHANNEL(x, A, n, k) 
%       additionally appends k trailing zeros.
%
%   Inputs:
%       x : vector (row or column) — signal samples
%       A : scalar amplitude scaling factor (default 1)
%       n : nonnegative integer — delay in samples (default 0)
%       k : nonnegative integer — trailing zero padding (default 0)
%
%   Output:
%       y : column vector after scaling, delay, and padding
%
%   Example:
%       x = [1; 2; 3];
%       y = dummychannel(x, 2, 1, 2)
%       % -> [0; 2; 4; 6; 0; 0]
%
%   See also: sender, receiver

    % ---- default args ---------------------------------------------------
    if nargin < 4, k = 0; end
    if nargin < 3, n = 0; end
    if nargin < 2, A = 1; end

    % ---- validations ----------------------------------------------------
    validateattributes(x, {'numeric'}, {'vector'}, mfilename, 'x', 1);
    validateattributes(A, {'numeric'}, {'scalar'}, mfilename, 'A', 2);
    validateattributes(n, {'numeric'}, {'scalar','integer','nonnegative'}, mfilename, 'n', 3);
    validateattributes(k, {'numeric'}, {'scalar','integer','nonnegative'}, mfilename, 'k', 4);

    % ---- core processing ------------------------------------------------
    x = x(:);  % ensure column vector
    y = A * [zeros(n,1); x; zeros(k,1)];
end
