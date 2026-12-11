function [noiseAnalysis, noiseDetails] = analyzeNoise(imageInput)
%ANALYZENOISE Heuristic estimation of noise characteristics in a 2D or RGB image.
%   [noiseAnalysis, noiseDetails] = analyzeNoise(imageInput) evaluates
%   normalized grayscale statistics to estimate residual noise amplitude
%   (Immerkaer operator), impulse spikes (salt-and-pepper), intensity-dependent
%   variance (speckle/Poisson), and additive Gaussian characteristics.
%
%   NOTE: Single-image noise classification is heuristic and cannot uniquely
%   separate all noise models (such as Poisson vs. Gaussian/Speckle) without
%   sensor/reference metadata. Numeric fields are returned in noiseAnalysis,
%   while confidence and uncertainty notes are provided in noiseDetails.

    [workImg, meta] = prepareImage(imageInput, 'analyzeNoise');

    if meta.isRGB
        grayImg = rgb2gray(workImg);
    else
        grayImg = workImg;
    end

    noiseAnalysis = struct();
    noiseDetails = struct( ...
        'DominantType', 'uncertain', ...
        'Confidence', 'low', ...
        'IsUncertain', true, ...
        'EstimatedNoiseStd', 0.0, ...
        'ImpulseRatio', 0.0, ...
        'Notes', '');

    % Guard against constant or near-constant images
    intensitySpan = max(grayImg(:)) - min(grayImg(:));
    if meta.isConstant || intensitySpan < 1e-6
        noiseAnalysis.Uniforme = intensitySpan;
        noiseAnalysis.EstimatedNoiseStd = 0.0;
        noiseAnalysis.ImpulseRatio = 0.0;
        noiseAnalysis.UncertainFlag = 1;
        noiseDetails.DominantType = 'constant_or_uniform';
        noiseDetails.Confidence = 'high';
        noiseDetails.IsUncertain = false;
        noiseDetails.Notes = 'Image is constant or near-constant; noise distribution cannot be inferred.';
        return;
    end

    [M, N] = size(grayImg);
    if M < 7 || N < 7
        noiseAnalysis.EstimatedNoiseStd = std(grayImg(:));
        noiseAnalysis.ImpulseRatio = 0.0;
        noiseAnalysis.UncertainFlag = 1;
        noiseDetails.EstimatedNoiseStd = noiseAnalysis.EstimatedNoiseStd;
        noiseDetails.Notes = 'Image is too small (< 7x7) for reliable spatial noise estimation.';
        return;
    end

    % 1. Salt-and-pepper impulse check: extreme values isolated from local median
    medFiltered = medfilt2(grayImg, [3 3], 'symmetric');
    diffMed = abs(grayImg - medFiltered);
    extremeMask = (grayImg <= 0.01) | (grayImg >= 0.99);
    impulseMask = extremeMask & (diffMed > 0.25);
    impulseRatio = sum(impulseMask(:)) / numel(grayImg);
    if impulseRatio > 0.005
        noiseAnalysis.SaltAndPepper = impulseRatio;
    end

    % 2. Robust additive noise std via Immerkaer 3x3 operator on pixels
    %    whose 3x3 stencil contains NO detected impulse spikes
    immKernel = [1 -2 1; -2 4 -2; 1 -2 1];
    convResp = conv2(grayImg, immKernel, 'valid');
    if impulseRatio > 0.005
        dilatedImpulse = conv2(double(impulseMask), ones(3), 'valid') > 0;
        validMask = ~dilatedImpulse;
        if sum(validMask(:)) >= 25
            sigmaEst = sqrt(pi / 2) * mean(abs(convResp(validMask))) / 6.0;
        else
            sigmaEst = sqrt(pi / 2) * mean(abs(convResp(:))) / 6.0;
        end
    else
        sigmaEst = sqrt(pi / 2) * mean(abs(convResp(:))) / 6.0;
    end

    % 3. Smooth-patch mean vs local noise std analysis to distinguish additive vs multiplicative
    [gx, gy] = gradient(medFiltered);
    gradMag = hypot(gx, gy);
    gradCutoff = max(prctile(gradMag(:), 65), 1e-4);
    if impulseRatio > 0.005
        smoothMask = (gradMag <= gradCutoff) & ~(imdilate(impulseMask, ones(3)));
    else
        smoothMask = (gradMag <= gradCutoff);
    end

    localMean = conv2(grayImg, ones(5) / 25.0, 'same');
    localStd = stdfilt(grayImg, ones(5));
    patchMeans = localMean(smoothMask);
    patchStds = localStd(smoothMask);

    % Exclude near-0 / near-1 clipping zones so boundary truncation does not mimic multiplicative noise
    midMask = (patchMeans > 0.15) & (patchMeans < 0.85);
    corrMeanStd = 0.0;
    corrMeanVar = 0.0;
    if sum(midMask) >= 30 && std(patchMeans(midMask)) > 1e-4 && std(patchStds(midMask)) > 1e-6
        pm = patchMeans(midMask);
        ps = patchStds(midMask);
        pv = ps .^ 2;
        cMatStd = corrcoef(pm, ps);
        cMatVar = corrcoef(pm, pv);
        corrMeanStd = cMatStd(1, 2);
        corrMeanVar = cMatVar(1, 2);
    end

    % Properly scaled residual normality check on smooth residuals
    residual = grayImg - medFiltered;
    smoothRes = residual(smoothMask);
    gaussScore = NaN;
    if numel(smoothRes) >= 100 && std(smoothRes) > 1e-4
        resStd = std(smoothRes);
        resMean = mean(smoothRes);
        [counts, edges] = histcounts(smoothRes, 32);
        binWidth = edges(2) - edges(1);
        centers = edges(1:end-1) + 0.5 * binWidth;
        expected = numel(smoothRes) * binWidth * normpdf(centers, resMean, resStd);
        validBins = expected >= 5;
        if sum(validBins) >= 5
            chi2Norm = sum(((counts(validBins) - expected(validBins)) .^ 2) ./ expected(validBins)) / sum(validBins);
            gaussScore = chi2Norm;
        end
    end

    hasSignificantNoise = (sigmaEst > 0.015) || (impulseRatio > 0.005);
    if hasSignificantNoise
        if impulseRatio > 0.005 && sigmaEst <= 0.025
            noiseDetails.DominantType = 'salt_and_pepper';
            noiseDetails.Confidence = 'high';
            noiseDetails.IsUncertain = false;
            noiseDetails.Notes = 'Isolated boundary impulse spikes detected relative to local 3x3 median.';
        elseif (corrMeanStd > 0.50 || corrMeanVar > 0.50) && sigmaEst > 0.015
            % Intensity-dependent noise: heuristic score for Speckle vs Poisson
            if corrMeanStd >= corrMeanVar
                noiseAnalysis.Speckle = corrMeanStd;
                noiseDetails.DominantType = 'multiplicative_speckle_candidate';
            else
                noiseAnalysis.Poisson = corrMeanVar;
                noiseDetails.DominantType = 'shot_poisson_candidate';
            end
            noiseDetails.Confidence = 'moderate';
            noiseDetails.IsUncertain = true;
            noiseDetails.Notes = 'Intensity-dependent local noise variance detected; multiplicative speckle and shot/Poisson noise cannot be separated definitively without sensor gain.';
        elseif sigmaEst > 0.015
            noiseAnalysis.Gaussien = sigmaEst;
            if ~isnan(gaussScore) && gaussScore < 5.0
                noiseDetails.Confidence = 'moderate';
                noiseDetails.IsUncertain = false;
            else
                noiseDetails.Confidence = 'low';
                noiseDetails.IsUncertain = true;
            end
            noiseDetails.DominantType = 'additive_gaussian_candidate';
            noiseDetails.Notes = 'Spatially uniform residual noise detected; reported value is Immerkaer estimated std on normalized [0,1] scale.';
        end

        if impulseRatio > 0.005 && ~strcmp(noiseDetails.DominantType, 'salt_and_pepper')
            noiseDetails.Notes = [noiseDetails.Notes ' Mixed impulse spikes also present.'];
        end
    else
        noiseAnalysis.AucunBruit = sigmaEst;
        noiseDetails.DominantType = 'low_or_clean';
        noiseDetails.Confidence = 'moderate';
        noiseDetails.IsUncertain = false;
        noiseDetails.Notes = 'Estimated residual noise is low (<= 0.015 normalized std) with negligible impulse spikes.';
    end

    noiseAnalysis.EstimatedNoiseStd = sigmaEst;
    noiseAnalysis.ImpulseRatio = impulseRatio;
    noiseAnalysis.UncertainFlag = double(noiseDetails.IsUncertain);
    noiseDetails.EstimatedNoiseStd = sigmaEst;
    noiseDetails.ImpulseRatio = impulseRatio;
end
