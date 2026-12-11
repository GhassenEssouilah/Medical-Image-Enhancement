function cnr = calculateCNR(imageOrSignal, signalMaskOrNoise, noiseMask)
%CALCULATECNR Compute Contrast-to-Noise Ratio (CNR) for two image regions.
%   cnr = calculateCNR(image, signalMask, noiseMask) computes CNR between
%   foreground signalMask and background noiseMask (both logical arrays of
%   the same 2D size as image; RGB images are converted to luminance).
%
%   cnr = calculateCNR(signalRegion, noiseRegion) computes CNR directly from
%   two non-empty numeric arrays representing extracted signal and noise
%   intensities.
%
%   Formula: CNR = |mean(S) - mean(N)| / sqrt(var(S) + var(N))

    if nargin == 3
        [workImg, meta] = prepareImage(imageOrSignal, 'calculateCNR');
        if meta.isRGB
            grayImg = rgb2gray(workImg);
        else
            grayImg = workImg;
        end

        if ~islogical(signalMaskOrNoise) || ~islogical(noiseMask) || ...
                ~isequal(size(signalMaskOrNoise), size(grayImg)) || ...
                ~isequal(size(noiseMask), size(grayImg))
            error('MedicalImageEnhancement:InvalidMask', ...
                'calculateCNR requires logical signalMask and noiseMask matching the 2D image dimensions.');
        end
        if ~any(signalMaskOrNoise(:)) || ~any(noiseMask(:))
            error('MedicalImageEnhancement:EmptyRegion', ...
                'calculateCNR signalMask and noiseMask must each contain at least one true pixel.');
        end

        sigVals = grayImg(signalMaskOrNoise);
        noiseVals = grayImg(noiseMask);
    elseif nargin == 2
        sigVals = double(imageOrSignal(:));
        noiseVals = double(signalMaskOrNoise(:));
        if isempty(sigVals) || isempty(noiseVals) || ...
                ~isnumeric(imageOrSignal) || ~isnumeric(signalMaskOrNoise) || ...
                any(~isfinite(sigVals)) || any(~isfinite(noiseVals))
            error('MedicalImageEnhancement:InvalidRegion', ...
                'calculateCNR requires two non-empty finite numeric arrays.');
        end
    else
        error('MedicalImageEnhancement:InvalidArguments', ...
            'Usage: calculateCNR(image, signalMask, noiseMask) or calculateCNR(signalRegion, noiseRegion).');
    end

    meanSig = mean(sigVals);
    meanNoise = mean(noiseVals);
    varSig = var(sigVals, 1);
    varNoise = var(noiseVals, 1);
    denom = sqrt(varSig + varNoise);
    diffMean = abs(meanSig - meanNoise);

    if denom <= eps(max(1.0, diffMean))
        if diffMean <= eps(max(1.0, abs(meanSig)))
            cnr = 0.0;
        else
            error('MedicalImageEnhancement:ZeroVariance', ...
                'calculateCNR cannot divide by zero combined standard deviation when region means differ.');
        end
    else
        cnr = diffMean / denom;
    end
end
