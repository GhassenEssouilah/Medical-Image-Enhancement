function [imgOut, kappaUsed, numIterUsed] = anisotropic_diffusion_auto(imgInput, numIter, deltaT, kappa)
%ANISOTROPIC_DIFFUSION_AUTO Perona-Malik edge-preserving anisotropic diffusion.
%   [imgOut, kappaUsed, numIterUsed] = anisotropic_diffusion_auto(imgInput, numIter, deltaT, kappa)
%   solves I(t+1) = I(t) + deltaT * div(c(|grad(I)|) * grad(I)) using a
%   4-connected explicit finite-difference scheme with Neumann boundary
%   conditions and exponential conductance c(g) = exp(-(g / kappa)^2).
%
%   Stability constraint: 0 < deltaT <= 0.25 for 4-neighbor scheme.
%   If the image is constant or kappa is near zero, returns input unchanged.

    [workImg, meta] = prepareImage(imgInput, 'anisotropic_diffusion_auto');

    if nargin < 2 || isempty(numIter)
        numIter = 15;
    end
    if ~isscalar(numIter) || ~isnumeric(numIter) || ~isreal(numIter) || ...
            ~isfinite(numIter) || numIter < 0 || floor(numIter) ~= numIter
        error('MedicalImageEnhancement:InvalidParameter', ...
            'anisotropic_diffusion_auto numIter must be a non-negative integer scalar.');
    end

    if nargin < 3 || isempty(deltaT)
        deltaT = 0.20;
    end
    if ~isscalar(deltaT) || ~isnumeric(deltaT) || ~isreal(deltaT) || ...
            ~isfinite(deltaT) || deltaT <= 0 || deltaT > 0.25
        error('MedicalImageEnhancement:StabilityViolation', ...
            'anisotropic_diffusion_auto deltaT must satisfy 0 < deltaT <= 0.25 for numerical stability.');
    end

    customKappa = (nargin >= 4 && ~isempty(kappa));
    if customKappa
        if ~isscalar(kappa) || ~isnumeric(kappa) || ~isreal(kappa) || ~isfinite(kappa) || kappa <= 0
            error('MedicalImageEnhancement:InvalidParameter', ...
                'anisotropic_diffusion_auto kappa must be a positive finite scalar.');
        end
    end

    nChannels = size(workImg, 3);
    outWork = zeros(size(workImg));
    kappaUsed = 0.0;

    for c = 1:nChannels
        u = workImg(:, :, c);
        if meta.isConstant || numIter == 0
            outWork(:, :, c) = u;
            continue;
        end

        if customKappa
            kVal = double(kappa);
        else
            kVal = estimateKappa(u);
        end
        kappaUsed = kVal;

        if kVal <= 1e-8
            outWork(:, :, c) = u;
            continue;
        end

        for iter = 1:numIter
            uPad = padarray(u, [1 1], 'replicate');
            dN = uPad(1:end-2, 2:end-1) - u;
            dS = uPad(3:end,   2:end-1) - u;
            dW = uPad(2:end-1, 1:end-2) - u;
            dE = uPad(2:end-1, 3:end  ) - u;

            cN = exp(-(dN ./ kVal) .^ 2);
            cS = exp(-(dS ./ kVal) .^ 2);
            cW = exp(-(dW ./ kVal) .^ 2);
            cE = exp(-(dE ./ kVal) .^ 2);

            u = u + double(deltaT) * (cN .* dN + cS .* dS + cW .* dW + cE .* dE);
        end

        outWork(:, :, c) = u;
    end

    imgOut = restoreImageType(outWork, meta, true);
    numIterUsed = double(numIter);
end

function kappa = estimateKappa(u)
%ESTIMATEKAPPA Robust edge-gradient threshold using scaled MAD of gradients.
    [gx, gy] = gradient(u);
    gMag = hypot(gx, gy);
    medG = median(gMag(:));
    madG = median(abs(gMag(:) - medG));
    kappa = max(2.2 * madG, 0.03);
    if max(gMag(:)) <= 1e-8
        kappa = 0.0;
    end
end
