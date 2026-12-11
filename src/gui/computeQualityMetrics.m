function [metrics, textOut] = computeQualityMetrics(candidateImg, refCleanImg, sigMask, noiseMask, isBinary)
%COMPUTEQUALITYMETRICS Compute honest reference & no-reference quality metrics.
%   [metrics, textOut] = computeQualityMetrics(candidateImg, refCleanImg, sigMask, noiseMask, isBinary)
%   - No-Reference: computes BRISQUE via safeBrisque (skipping binary masks,
%     constant images, and images < 16x16).
%   - Reference PSNR / SSIM: computed ONLY when refCleanImg is explicitly
%     provided and not binary; never uses a noisy input as ground truth.
%   - ROI CNR: computed via calculateCNR ONLY when valid signalMask &
%     noiseMask are explicitly defined.

    if nargin < 2, refCleanImg = []; end
    if nargin < 3, sigMask = []; end
    if nargin < 4, noiseMask = []; end
    if nargin < 5, isBinary = islogical(candidateImg); end

    metrics = struct( ...
        'Brisque', NaN, ...
        'RefPSNR', NaN, ...
        'RefSSIM', NaN, ...
        'CNR',     NaN, ...
        'BrisqueNote', '', ...
        'ReferenceNote', '', ...
        'CNRNote', '');

    if isempty(candidateImg)
        textOut = 'No processed image available.';
        return;
    end

    if isBinary
        metrics.BrisqueNote = 'N/A for binary segmentation output';
    else
        bScore = safeBrisque(candidateImg);
        if isnan(bScore)
            metrics.BrisqueNote = 'Unavailable (constant image or < 16x16)';
        else
            metrics.Brisque = bScore;
            metrics.BrisqueNote = sprintf('%.2f (no-ref, lower is better)', bScore);
        end
    end

    if ~isempty(refCleanImg) && ~isBinary && isequal(size(candidateImg, 1), size(refCleanImg, 1)) && ...
            isequal(size(candidateImg, 2), size(refCleanImg, 2))
        [dCand, ~] = prepareImage(candidateImg, 'computeQualityMetrics');
        [dRef, ~]  = prepareImage(refCleanImg, 'computeQualityMetrics');
        if size(dCand, 3) ~= size(dRef, 3)
            if size(dCand, 3) == 3, dCand = rgb2gray(dCand); end
            if size(dRef, 3) == 3,  dRef  = rgb2gray(dRef);  end
        end
        metrics.RefPSNR = psnr(dCand, dRef);
        metrics.RefSSIM = ssim(dCand, dRef);
        metrics.ReferenceNote = sprintf('PSNR=%.2f dB | SSIM=%.4f (vs. clean reference)', ...
            metrics.RefPSNR, metrics.RefSSIM);
    elseif isBinary
        metrics.ReferenceNote = 'N/A (binary segmentation mask)';
    else
        metrics.ReferenceNote = 'Unavailable (no clean ground-truth reference loaded)';
    end

    if ~isempty(sigMask) && ~isempty(noiseMask) && ~isBinary
        try
            cnrVal = calculateCNR(candidateImg, sigMask, noiseMask);
            metrics.CNR = cnrVal;
            metrics.CNRNote = sprintf('%.4f (explicit ROI masks)', cnrVal);
        catch ME
            metrics.CNRNote = sprintf('Unavailable (%s)', ME.message);
        end
    else
        metrics.CNRNote = 'Unavailable (no signal/noise ROI masks defined)';
    end

    textOut = sprintf([ ...
        '--- Quality Metrics ---\n' ...
        'BRISQUE (No-Ref): %s\n' ...
        'Ref PSNR / SSIM: %s\n' ...
        'ROI CNR: %s'], ...
        metrics.BrisqueNote, metrics.ReferenceNote, metrics.CNRNote);
end
