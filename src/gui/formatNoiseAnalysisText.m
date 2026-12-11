function summaryText = formatNoiseAnalysisText(info, noiseAnalysis, noiseDetails)
%FORMATNOISEANALYSISTEXT Format loaded image metadata & heuristic noise output.
%   summaryText = formatNoiseAnalysisText(info, noiseAnalysis, noiseDetails)
%   presents technical non-PII image properties and clearly distinguishes a
%   single-image heuristic noise estimate from a definitive clinical diagnosis.

    lines = {};
    if isfield(info, 'FileName') && ~isempty(info.FileName)
        lines{end+1} = sprintf('Image: %s', info.FileName);
    end
    lines{end+1} = sprintf('Size: %s | Type: %s', mat2str(info.OrigSize), info.OrigClass);
    if isfield(info, 'TechnicalSummary') && ~isempty(info.TechnicalSummary)
        lines{end+1} = sprintf('DICOM Info: %s', info.TechnicalSummary);
    end

    lines{end+1} = '--- Heuristic Noise Estimate ---';
    lines{end+1} = sprintf('Estimated Class: %s', strrep(noiseDetails.DominantType, '_', ' '));
    lines{end+1} = sprintf('Confidence: %s (Uncertain=%d)', noiseDetails.Confidence, double(noiseDetails.IsUncertain));
    estStd = 0.0;
    impRatio = 0.0;
    if isfield(noiseDetails, 'EstimatedNoiseStd'), estStd = noiseDetails.EstimatedNoiseStd; end
    if isfield(noiseDetails, 'ImpulseRatio'),      impRatio = noiseDetails.ImpulseRatio;    end
    lines{end+1} = sprintf('Est. Noise Std: %.4f | Impulse Ratio: %.4f', estStd, impRatio);

    knownRules = {'SaltAndPepper', 'Uniforme', 'Gaussien', 'Speckle', 'Poisson', 'AucunBruit'};
    for k = 1:numel(knownRules)
        fn = knownRules{k};
        if isfield(noiseAnalysis, fn)
            lines{end+1} = sprintf('  Rule %-14s: %.4f', fn, noiseAnalysis.(fn)); %#ok<AGROW>
        end
    end
    lines{end+1} = sprintf('Note: %s (Non-diagnostic heuristic)', noiseDetails.Notes);

    summaryText = strjoin(lines, newline);
end
