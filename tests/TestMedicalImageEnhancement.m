classdef TestMedicalImageEnhancement < matlab.unittest.TestCase
%TESTMEDICALIMAGEENHANCEMENT Automated test suite for core MATLAB modules.

    properties
        Phantom
        RootDir
    end

    methods (TestClassSetup)
        function addProjectPaths(testCase)
            testCase.RootDir = fileparts(fileparts(mfilename('fullpath')));
            addpath(genpath(fullfile(testCase.RootDir, 'src')));
            addpath(fullfile(testCase.RootDir, 'examples'));
            testCase.Phantom = generateSyntheticPhantom(128, 42);
        end
    end

    methods (Test)
        function testPhantomReproducibility(testCase)
            p1 = generateSyntheticPhantom(128, 42);
            p2 = generateSyntheticPhantom(128, 42);
            testCase.verifyEqual(p1.clean, p2.clean);
            testCase.verifyEqual(p1.gaussian, p2.gaussian);
            testCase.verifyEqual(p1.saltPepper, p2.saltPepper);
            testCase.verifyEqual(p1.poisson, p2.poisson);
            testCase.verifyEqual(p1.speckle, p2.speckle);
            testCase.verifyGreaterThan(psnr(p1.clean, p1.gaussian), 15);
            testCase.verifyGreaterThan(psnr(p1.clean, p1.poisson), 15);
        end

        function testDatatypesAndRgbPreservation(testCase)
            baseGray = testCase.Phantom.gaussian;
            baseRgb  = cat(3, baseGray, flipud(baseGray), fliplr(baseGray));

            classes = {'double', 'single', 'uint8', 'uint16'};
            filterFns = {@Gaussian, @Median, @Wiener, @LowPassFilter, @GaborFilter, @anisotropic_diffusion_auto};
            transFns  = {@TransformationLinear, @transformationLogarithmique, @TransformationExponential, @TransformationGamma};

            for cIdx = 1:numel(classes)
                cls = classes{cIdx};
                gIn = castToClass(baseGray, cls);
                rIn = castToClass(baseRgb, cls);

                for fIdx = 1:numel(filterFns)
                    fn = filterFns{fIdx};
                    outG = fn(gIn);
                    outR = fn(rIn);
                    testCase.verifyClass(outG, cls);
                    testCase.verifyClass(outR, cls);
                    testCase.verifySize(outG, size(gIn));
                    testCase.verifySize(outR, size(rIn));
                    testCase.verifyTrue(all(isfinite(double(outG(:)))));
                    testCase.verifyTrue(all(isfinite(double(outR(:)))));
                end

                for tIdx = 1:numel(transFns)
                    fn = transFns{tIdx};
                    outG = fn(gIn);
                    outR = fn(rIn);
                    testCase.verifyClass(outG, cls);
                    testCase.verifyClass(outR, cls);
                    testCase.verifySize(outG, size(gIn));
                    testCase.verifySize(outR, size(rIn));
                    testCase.verifyTrue(all(isfinite(double(outG(:)))));
                    testCase.verifyTrue(all(isfinite(double(outR(:)))));
                end

                bwG = seuil_adaptatif(gIn);
                bwR = seuil_adaptatif(rIn);
                testCase.verifyClass(bwG, 'logical');
                testCase.verifyClass(bwR, 'logical');
                testCase.verifySize(bwG, [size(gIn, 1), size(gIn, 2)]);
                testCase.verifySize(bwR, [size(rIn, 1), size(rIn, 2)]);
            end
        end

        function testSmallAndConstantImages(testCase)
            smallImg = reshape(linspace(0, 1, 49), 7, 7);
            tinyImg  = [0.1 0.5; 0.3 0.9];
            constDbl = 0.5 * ones(32, 32);
            constZero = zeros(32, 32);
            constU8  = uint8(128 * ones(32, 32));

            allFns = {@Gaussian, @Median, @Wiener, @LowPassFilter, @GaborFilter, @anisotropic_diffusion_auto, ...
                      @TransformationLinear, @transformationLogarithmique, @TransformationExponential, @TransformationGamma};

            for k = 1:numel(allFns)
                fn = allFns{k};
                for sample = {smallImg, tinyImg, constDbl, constZero, constU8}
                    inImg = sample{1};
                    out = fn(inImg);
                    testCase.verifyClass(out, class(inImg));
                    testCase.verifySize(out, size(inImg));
                    testCase.verifyTrue(all(isfinite(double(out(:)))));
                end
            end

            % Diffusion & smoothing filters preserve constant values exactly
            testCase.verifyEqual(anisotropic_diffusion_auto(constDbl), constDbl, 'AbsTol', 1e-12);
            testCase.verifyEqual(Gaussian(constDbl), constDbl, 'AbsTol', 1e-12);
            testCase.verifyEqual(Median(constDbl), constDbl, 'AbsTol', 1e-12);
            testCase.verifyEqual(Wiener(constDbl), constDbl, 'AbsTol', 1e-12);
            testCase.verifyEqual(LowPassFilter(constDbl), constDbl, 'AbsTol', 1e-12);
            testCase.verifyEqual(anisotropic_diffusion_auto(constU8), constU8);

            % Gabor bandpass response on constant image is zero
            testCase.verifyEqual(GaborFilter(constDbl), constZero, 'AbsTol', 1e-12);

            % Constant threshold yields all-false logical mask
            testCase.verifyEqual(seuil_adaptatif(constDbl), false(32, 32));
        end

        function testOddImageDimensions(testCase)
            oddImg = testCase.Phantom.gaussian(1:125, 1:127);
            outLP = LowPassFilter(oddImg, 0.25, 2);
            outAD = anisotropic_diffusion_auto(oddImg, 10, 0.2);
            testCase.verifySize(outLP, [125 127]);
            testCase.verifySize(outAD, [125 127]);
            testCase.verifyTrue(all(isfinite(outLP(:))));
            testCase.verifyTrue(all(isfinite(outAD(:))));
        end

        function testInvalidInputsAndParameters(testCase)
            valid = testCase.Phantom.clean;

            testCase.verifyError(@() Gaussian([]), 'MedicalImageEnhancement:InvalidInput');
            testCase.verifyError(@() Median('invalid'), 'MedicalImageEnhancement:InvalidInput');
            testCase.verifyError(@() Wiener([NaN 0.2; 0.3 0.4]), 'MedicalImageEnhancement:NonFiniteInput');
            testCase.verifyError(@() LowPassFilter([Inf 0.2; 0.3 0.4]), 'MedicalImageEnhancement:NonFiniteInput');
            testCase.verifyError(@() anisotropic_diffusion_auto(ones(4, 4, 2)), 'MedicalImageEnhancement:InvalidDimensions');
            testCase.verifyError(@() TransformationGamma(1.0), 'MedicalImageEnhancement:InvalidDimensions');

            % Parameter validations
            testCase.verifyError(@() Gaussian(valid, -1), 'MedicalImageEnhancement:InvalidParameter');
            testCase.verifyError(@() Gaussian(valid, 1, 4), 'MedicalImageEnhancement:InvalidParameter');
            testCase.verifyError(@() Median(valid, 4), 'MedicalImageEnhancement:InvalidParameter');
            testCase.verifyError(@() Wiener(valid, 0), 'MedicalImageEnhancement:InvalidParameter');
            testCase.verifyError(@() LowPassFilter(valid, -0.1), 'MedicalImageEnhancement:InvalidParameter');
            testCase.verifyError(@() GaborFilter(valid, 0), 'MedicalImageEnhancement:InvalidParameter');
            testCase.verifyError(@() anisotropic_diffusion_auto(valid, 10, 0.30), 'MedicalImageEnhancement:StabilityViolation');
            testCase.verifyError(@() anisotropic_diffusion_auto(valid, 10, 0.2, -1), 'MedicalImageEnhancement:InvalidParameter');
            testCase.verifyError(@() transformationLogarithmique(valid, 0), 'MedicalImageEnhancement:InvalidParameter');
            testCase.verifyError(@() TransformationExponential(valid, 1, 50), 'MedicalImageEnhancement:InvalidParameter');
            testCase.verifyError(@() TransformationGamma(valid, -0.5), 'MedicalImageEnhancement:InvalidParameter');
            testCase.verifyError(@() seuil_adaptatif(valid, 4, 0.5), 'MedicalImageEnhancement:InvalidParameter');
            testCase.verifyError(@() seuil_adaptatif(valid, 5, 1.5), 'MedicalImageEnhancement:InvalidParameter');
        end

        function testTransformationMathematicalBehavior(testCase)
            ramp = repmat(linspace(0, 1, 64), 64, 1);

            % Log transform: parameter c must not be canceled by normalization
            logLow  = transformationLogarithmique(ramp, 0.5);
            logHigh = transformationLogarithmique(ramp, 1.0);
            testCase.verifyGreaterThan(max(abs(logHigh(:) - logLow(:))), 0.2);
            testCase.verifyEqual(logHigh(:, 1), zeros(64, 1), 'AbsTol', 1e-12);
            testCase.verifyEqual(logHigh(:, end), ones(64, 1), 'AbsTol', 1e-12);

            % Exponential transform: bounded [0,1], monotonic, k near 0 matches linear
            expNearZero = TransformationExponential(ramp, 1.0, 1e-10);
            testCase.verifyEqual(expNearZero, ramp, 'AbsTol', 1e-8);
            expSteep = TransformationExponential(ramp, 1.0, 10.0);
            testCase.verifyTrue(all(diff(expSteep(1, :)) >= 0));
            testCase.verifyEqual(expSteep(1, end), 1.0, 'AbsTol', 1e-12);

            % Gamma transform: gamma < 1 brightens midtones, gamma > 1 darkens midtones
            gBright = TransformationGamma(ramp, 0.5, 1.0);
            gDark   = TransformationGamma(ramp, 2.0, 1.0);
            midIdx = 32;
            testCase.verifyGreaterThan(gBright(1, midIdx), ramp(1, midIdx));
            testCase.verifyLessThan(gDark(1, midIdx), ramp(1, midIdx));

            % Linear transform: exact bounded mapping
            linOut = TransformationLinear(ramp, 2.0, -0.5);
            testCase.verifyEqual(linOut, min(max(2.0 * ramp - 0.5, 0), 1), 'AbsTol', 1e-12);
        end

        function testAnisotropicDiffusionStabilityAndDenoising(testCase)
            clean = testCase.Phantom.clean;
            noisy = testCase.Phantom.gaussian;

            out = anisotropic_diffusion_auto(noisy, 20, 0.20);
            % Discrete maximum principle check (zero overshoot)
            testCase.verifyGreaterThanOrEqual(min(out(:)), min(noisy(:)) - 1e-12);
            testCase.verifyLessThanOrEqual(max(out(:)), max(noisy(:)) + 1e-12);

            % Compare strictly against clean reference
            testCase.verifyGreaterThan(psnr(out, clean), psnr(noisy, clean));
            testCase.verifyGreaterThan(ssim(out, clean), ssim(noisy, clean));
        end

        function testControlledDenoisingAgainstCleanReference(testCase)
            clean = testCase.Phantom.clean;

            gNoisy = testCase.Phantom.gaussian;
            psnrG0 = psnr(gNoisy, clean);
            ssimG0 = ssim(gNoisy, clean);
            outGauss = Gaussian(gNoisy, 1.0, [5 5]);
            outWien  = Wiener(gNoisy, 5);
            outLP    = LowPassFilter(gNoisy, 0.25, 2);
            testCase.verifyGreaterThan(psnr(outGauss, clean), psnrG0);
            testCase.verifyGreaterThan(ssim(outGauss, clean), ssimG0);
            testCase.verifyGreaterThan(psnr(outWien, clean), psnrG0);
            testCase.verifyGreaterThan(psnr(outLP, clean), psnrG0);

            spNoisy = testCase.Phantom.saltPepper;
            outMed  = Median(spNoisy, 3);
            testCase.verifyGreaterThan(psnr(outMed, clean), psnr(spNoisy, clean) + 5.0);
            testCase.verifyGreaterThan(ssim(outMed, clean), ssim(spNoisy, clean) + 0.3);
        end

        function testNoiseAnalysisBehavior(testCase)
            p = testCase.Phantom;

            % Clean phantom with dark 0.08 background should not falsely trigger SaltAndPepper
            [naClean, detClean] = analyzeNoise(p.clean);
            testCase.verifyFalse(isfield(naClean, 'SaltAndPepper'));
            testCase.verifyEqual(detClean.DominantType, 'low_or_clean');

            % Salt-and-pepper noise detection
            [naSP, detSP] = analyzeNoise(p.saltPepper);
            testCase.verifyTrue(isfield(naSP, 'SaltAndPepper'));
            testCase.verifyGreaterThan(naSP.SaltAndPepper, 0.01);
            testCase.verifyEqual(detSP.DominantType, 'salt_and_pepper');

            % Gaussian noise std > clean std
            [naGauss, ~] = analyzeNoise(p.gaussian);
            testCase.verifyGreaterThan(naGauss.EstimatedNoiseStd, naClean.EstimatedNoiseStd * 2.0);
            testCase.verifyTrue(isfield(naGauss, 'Gaussien'));

            % Constant image and RGB input handling
            [naConst, detConst] = analyzeNoise(0.4 * ones(32, 32));
            testCase.verifyTrue(isfield(naConst, 'Uniforme'));
            testCase.verifyEqual(detConst.DominantType, 'constant_or_uniform');

            rgbNoisy = cat(3, p.gaussian, p.gaussian, p.gaussian);
            [naRgb, ~] = analyzeNoise(rgbNoisy);
            testCase.verifyTrue(all(structfun(@(x) isnumeric(x) && isfinite(x), naRgb)));
        end

        function testMetricsAndCNR(testCase)
            p = testCase.Phantom;
            cnrClean = calculateCNR(p.clean, p.signalMask, p.noiseMask);
            cnrNoisy = calculateCNR(p.gaussian, p.signalMask, p.noiseMask);
            testCase.verifyTrue(isfinite(cnrClean) && cnrClean > 5.0);
            testCase.verifyGreaterThan(cnrClean, cnrNoisy);

            % Direct 2-array CNR matches mask mode
            cnrArrays = calculateCNR(p.gaussian(p.signalMask), p.gaussian(p.noiseMask));
            testCase.verifyEqual(cnrArrays, cnrNoisy, 'AbsTol', 1e-12);

            % Zero-difference constant regions -> 0; differing zero-variance regions -> error
            testCase.verifyEqual(calculateCNR(ones(16), true(16), true(16)), 0.0);
            testCase.verifyError(@() calculateCNR([1 1], [0 0]), 'MedicalImageEnhancement:ZeroVariance');
            testCase.verifyError(@() calculateCNR(p.clean, false(128), p.noiseMask), 'MedicalImageEnhancement:EmptyRegion');
            testCase.verifyError(@() calculateCNR(p.clean, true(64), p.noiseMask), 'MedicalImageEnhancement:InvalidMask');
        end
    end
end

function out = castToClass(unitImg, cls)
    switch cls
        case 'uint8'
            out = im2uint8(unitImg);
        case 'uint16'
            out = im2uint16(unitImg);
        case 'single'
            out = single(unitImg);
        otherwise
            out = double(unitImg);
    end
end
