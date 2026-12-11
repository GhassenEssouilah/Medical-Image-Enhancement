function [filteredImage, cutoffUsed, qualityScore] = LowPassFilter(imageInput, cutoff, order)
%LOWPASSFILTER Apply smooth 2D Butterworth frequency-domain low-pass filtering.
%   [filteredImage, cutoffUsed, qualityScore] = LowPassFilter(imageInput, cutoff, order)
%   filters each channel in the 2D FFT domain using a Butterworth transfer
%   function H(u,v) = 1 / (1 + (D(u,v)/D0)^(2*order)) centered cleanly for
%   both even and odd image dimensions to avoid ringing and grid shifts.
%
%   Inputs:
%     imageInput - 2D grayscale or MxNx3 RGB image (uint8, uint16, single, double).
%     cutoff     - Either normalized frequency in (0, 0.5] (default: 0.25,
%                  cycles/pixel relative to Nyquist=0.5) or positive pixel
%                  radius > 1 when explicit radius is preferred.
%     order      - Positive finite Butterworth order (default: 2).
%
%   Outputs:
%     filteredImage - Filtered image preserving input class and dimensions.
%     cutoffUsed    - Effective pixel cutoff radius D0 applied in FFT space.
%     qualityScore  - No-reference BRISQUE score (NaN for small/constant images).

    [workImg, meta] = prepareImage(imageInput, 'LowPassFilter');

    if nargin < 2 || isempty(cutoff)
        cutoff = 0.25;
    end
    if ~isscalar(cutoff) || ~isnumeric(cutoff) || ~isreal(cutoff) || ~isfinite(cutoff) || cutoff <= 0
        error('MedicalImageEnhancement:InvalidParameter', ...
            'LowPassFilter cutoff must be a positive finite scalar.');
    end

    if nargin < 3 || isempty(order)
        order = 2;
    end
    if ~isscalar(order) || ~isnumeric(order) || ~isreal(order) || ~isfinite(order) || order <= 0
        error('MedicalImageEnhancement:InvalidParameter', ...
            'LowPassFilter order must be a positive finite scalar.');
    end

    [M, N, nChannels] = size(workImg);
    if cutoff <= 0.5
        D0 = double(cutoff) * min(M, N);
    else
        D0 = double(cutoff);
    end
    D0 = max(D0, 1.0);

    % Exact centered frequency grid matching fftshift for both even and odd M, N
    uAxis = (0:M-1) - floor(M / 2);
    vAxis = (0:N-1) - floor(N / 2);
    [V, U] = meshgrid(vAxis, uAxis);
    D = hypot(U, V);
    H = 1.0 ./ (1.0 + (D ./ D0) .^ (2.0 * double(order)));

    outWork = zeros(size(workImg));
    for c = 1:nChannels
        if meta.isConstant
            outWork(:, :, c) = workImg(:, :, c);
        else
            Fshift = fftshift(fft2(workImg(:, :, c)));
            imgBack = real(ifft2(ifftshift(H .* Fshift)));
            outWork(:, :, c) = imgBack;
        end
    end

    filteredImage = restoreImageType(outWork, meta, true);
    cutoffUsed = D0;
    if nargout >= 3
        qualityScore = safeBrisque(outWork);
    end
end
