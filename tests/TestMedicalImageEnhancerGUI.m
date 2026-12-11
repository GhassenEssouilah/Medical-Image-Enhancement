classdef TestMedicalImageEnhancerGUI < matlab.uitest.TestCase
%TESTMEDICALIMAGEENHANCERGUI Automated UI and integration tests for MedicalImageEnhancer.

    properties
        App
        Phantom
        RootDir
    end

    methods (TestClassSetup)
        function setupPathsAndPhantom(testCase)
            testCase.RootDir = fileparts(fileparts(mfilename('fullpath')));
            run(fullfile(testCase.RootDir, 'startup.m'));
            testCase.Phantom = generateSyntheticPhantom(128, 42);
        end
    end

    methods (TestMethodSetup)
        function launchApp(testCase)
            testCase.App = MedicalImageEnhancer();
            testCase.addTeardown(@() deleteIfValid(testCase.App));
        end
    end

    methods (Test)
        function testAppInstantiationAndStartupPaths(testCase)
            testCase.verifyClass(testCase.App, 'MedicalImageEnhancer');
            testCase.verifyTrue(isvalid(testCase.App.UIFigure));

            % Verify dropdown catalogs have no duplicates and include Exponential
            fItems = testCase.App.LesfiltresDropDown.Items;
            tItems = testCase.App.lestransformationsDropDown.Items;
            testCase.verifyEqual(numel(fItems), numel(unique(fItems)));
            testCase.verifyEqual(numel(tItems), numel(unique(tItems)));
            testCase.verifyTrue(ismember('Exponential', tItems));
            testCase.verifyTrue(ismember('Anisotropic Diffusion', fItems));

            % Verify zero global variables were created by the app
            testCase.verifyEmpty(who('global'));
        end

        function testEmptyImageCallbacksSafe(testCase)
            testCase.press(testCase.App.filtrerButton);
            s1 = testCase.App.getAppStateSnapshot();
            testCase.verifyEmpty(s1.ProcessedImage);
            testCase.verifyNotEmpty(s1.LastError);

            testCase.press(testCase.App.egaliserButton);
            s2 = testCase.App.getAppStateSnapshot();
            testCase.verifyEmpty(s2.TransformedImage);
            testCase.verifyNotEmpty(s2.LastError);
        end

        function testFileLoadingAndErrorHandling(testCase)
            tmpDir = tempname;
            mkdir(tmpDir);
            cleanupDir = onCleanup(@() rmdir(tmpDir, 's'));

            pngGrayPath  = fullfile(tmpDir, 'synthetic_gray.png');
            jpgGrayPath  = fullfile(tmpDir, 'synthetic_gray.jpg');
            pngRgbPath   = fullfile(tmpDir, 'synthetic_rgb.png');
            jpgRgbPath   = fullfile(tmpDir, 'synthetic_rgb.jpg');
            tifPath      = fullfile(tmpDir, 'synthetic_gray.tif');
            bmpPath      = fullfile(tmpDir, 'synthetic_rgb.bmp');
            constPath    = fullfile(tmpDir, 'constant.png');
            tinyPath     = fullfile(tmpDir, 'tiny2x2.png');
            dcmPath      = fullfile(tmpDir, 'synthetic_single.dcm');
            dcmMultiPath = fullfile(tmpDir, 'synthetic_multi.dcm');
            badExtPath   = fullfile(tmpDir, 'bad.txt');
            corruptPath  = fullfile(tmpDir, 'corrupt.png');

            u8Gray = im2uint8(testCase.Phantom.gaussian);
            u16Gray = im2uint16(testCase.Phantom.clean);
            rgbU8 = cat(3, u8Gray, im2uint8(testCase.Phantom.clean), fliplr(u8Gray));

            imwrite(u8Gray, pngGrayPath);
            imwrite(u8Gray, jpgGrayPath);
            imwrite(rgbU8, pngRgbPath);
            imwrite(rgbU8, jpgRgbPath);
            imwrite(u16Gray, tifPath);
            imwrite(rgbU8, bmpPath);
            imwrite(uint8(120 * ones(32, 32)), constPath);
            imwrite(uint8([10 50; 150 220]), tinyPath);

            % Generate synthetic single-frame & multi-frame DICOMs with dummy PII tags
            % to confirm loadMedicalImageFile never exposes Patient/Institution fields
            dcmMeta = struct('Modality', 'OT', 'PatientName', struct('FamilyName', 'SYNTHETIC_DOE'), ...
                             'PatientID', 'SYNTH-000', 'PatientBirthDate', '19000101', ...
                             'InstitutionName', 'SYNTHETIC_CLINIC');
            dicomwrite(u16Gray, dcmPath, dcmMeta);
            multiVol = reshape(cat(3, u16Gray, u16Gray, u16Gray), 128, 128, 1, 3);
            dicomwrite(multiVol, dcmMultiPath, dcmMeta);

            [gPng, iPng] = loadMedicalImageFile(pngGrayPath);
            testCase.verifyClass(gPng, 'uint8'); testCase.verifySize(gPng, [128 128]);
            testCase.verifyEqual(iPng.Format, '.png'); testCase.verifyFalse(iPng.IsRGB);

            [gJpg, iJpg] = loadMedicalImageFile(jpgGrayPath);
            testCase.verifyClass(gJpg, 'uint8'); testCase.verifySize(gJpg, [128 128]);
            testCase.verifyEqual(iJpg.Format, '.jpg'); testCase.verifyFalse(iJpg.IsRGB);

            [rPng, iRPng] = loadMedicalImageFile(pngRgbPath);
            testCase.verifyClass(rPng, 'uint8'); testCase.verifySize(rPng, [128 128 3]);
            testCase.verifyTrue(iRPng.IsRGB);

            [rJpg, iRJpg] = loadMedicalImageFile(jpgRgbPath);
            testCase.verifyClass(rJpg, 'uint8'); testCase.verifySize(rJpg, [128 128 3]);
            testCase.verifyTrue(iRJpg.IsRGB);

            [gTif, iTif] = loadMedicalImageFile(tifPath);
            testCase.verifyClass(gTif, 'uint16'); testCase.verifySize(gTif, [128 128]);
            testCase.verifyEqual(iTif.Format, '.tif');

            [rBmp, iBmp] = loadMedicalImageFile(bmpPath);
            testCase.verifyClass(rBmp, 'uint8'); testCase.verifySize(rBmp, [128 128 3]);
            testCase.verifyTrue(iBmp.IsRGB);

            [gConst, iConst] = loadMedicalImageFile(constPath);
            testCase.verifyTrue(iConst.IsConstant);
            testCase.verifySize(gConst, [32 32]);

            [gTiny, iTiny] = loadMedicalImageFile(tinyPath);
            testCase.verifySize(gTiny, [2 2]);
            testCase.verifyEqual(iTiny.OrigClass, 'uint8');

            [gDcm, iDcm] = loadMedicalImageFile(dcmPath);
            testCase.verifyClass(gDcm, 'uint16'); testCase.verifySize(gDcm, [128 128]);
            testCase.verifyTrue(iDcm.IsDicom);
            testCase.verifyTrue(contains(iDcm.TechnicalSummary, 'Modality=OT'));
            testCase.verifyFalse(contains(iDcm.TechnicalSummary, 'SYNTHETIC_DOE'));
            testCase.verifyFalse(contains(iDcm.TechnicalSummary, 'SYNTH-000'));
            testCase.verifyFalse(contains(iDcm.TechnicalSummary, 'SYNTHETIC_CLINIC'));

            [gMulti, iMulti] = loadMedicalImageFile(dcmMultiPath);
            testCase.verifyClass(gMulti, 'uint16'); testCase.verifySize(gMulti, [128 128]);
            testCase.verifyTrue(iMulti.IsMultiFrameSlice1);

            fid = fopen(badExtPath, 'w'); fprintf(fid, 'not an image'); fclose(fid);
            fid2 = fopen(corruptPath, 'w'); fprintf(fid2, 'corrupt png bytes'); fclose(fid2);
            testCase.verifyError(@() loadMedicalImageFile(badExtPath), 'MedicalImageEnhancement:UnsupportedFormat');
            testCase.verifyError(@() loadMedicalImageFile(fullfile(tmpDir, 'missing.png')), 'MedicalImageEnhancement:FileNotFound');
            testCase.verifyError(@() loadMedicalImageFile(corruptPath), 'MATLAB:imagesci:imread:fileFormat');
            clear cleanupDir;
        end

        function testFilterSelectionAndMetricsViaUI(testCase)
            p = testCase.Phantom;

            % Case A: Loaded without clean ground-truth reference or ROI masks
            testCase.App.loadImageData(p.gaussian, 'NoRef_Gaussian');
            sInit = testCase.App.getAppStateSnapshot();
            testCase.verifyFalse(sInit.HasReference);
            testCase.verifyFalse(sInit.HasRoiMasks);

            testCase.choose(testCase.App.LesfiltresDropDown, 'Gaussian Smoothing');
            testCase.press(testCase.App.filtrerButton);
            sNoRef = testCase.App.getAppStateSnapshot();
            testCase.verifySize(sNoRef.ProcessedImage, [128 128]);
            testCase.verifyTrue(isnan(sNoRef.QualityMetrics.Filter.RefPSNR));
            testCase.verifyTrue(isnan(sNoRef.QualityMetrics.Filter.RefSSIM));
            testCase.verifyTrue(isnan(sNoRef.QualityMetrics.Filter.CNR));
            testCase.verifyTrue(isfinite(sNoRef.QualityMetrics.Filter.Brisque));
            testCase.verifyTrue(contains(strjoin(testCase.App.TextArea_2.Value, ' '), 'Unavailable'));

            % Case B: Loaded with clean phantom reference and ROI masks
            testCase.App.loadImageData(p.gaussian, 'Phantom_Gaussian', p.clean, p.signalMask, p.noiseMask);
            filtersToRun = testCase.App.LesfiltresDropDown.Items;
            for k = 1:numel(filtersToRun)
                fName = filtersToRun{k};
                testCase.choose(testCase.App.LesfiltresDropDown, fName);
                testCase.press(testCase.App.filtrerButton);
                s = testCase.App.getAppStateSnapshot();
                testCase.verifyEmpty(s.LastError);
                testCase.verifySize(s.ProcessedImage, [128 128]);
                if contains(fName, 'Gabor')
                    testCase.verifyTrue(isnan(s.QualityMetrics.Filter.RefPSNR));
                else
                    testCase.verifyTrue(isfinite(s.QualityMetrics.Filter.RefPSNR));
                    testCase.verifyTrue(isfinite(s.QualityMetrics.Filter.CNR));
                end
            end
        end

        function testTransformSelectionAndBinaryThresholdViaUI(testCase)
            p = testCase.Phantom;
            testCase.App.loadImageData(p.clean, 'Phantom_Clean', p.clean, p.signalMask, p.noiseMask);

            transformsToRun = testCase.App.lestransformationsDropDown.Items;
            for k = 1:numel(transformsToRun)
                tName = transformsToRun{k};
                testCase.choose(testCase.App.lestransformationsDropDown, tName);
                testCase.press(testCase.App.egaliserButton);
                s = testCase.App.getAppStateSnapshot();
                testCase.verifyEmpty(s.LastError);
                testCase.verifySize(s.TransformedImage, [128 128]);

                if contains(tName, 'Adaptive Thresholding')
                    testCase.verifyClass(s.TransformedImage, 'logical');
                    testCase.verifyTrue(isnan(s.QualityMetrics.Transform.Brisque));
                    testCase.verifyTrue(contains(strjoin(testCase.App.TextArea2.Value, ' '), 'Binary'));
                else
                    testCase.verifyClass(s.TransformedImage, 'double');
                end
            end
        end

        function testInvalidParametersViaUI(testCase)
            testCase.App.loadImageData(testCase.Phantom.gaussian, 'ParamTest');

            % Invalid negative sigma for Gaussian
            testCase.choose(testCase.App.LesfiltresDropDown, 'Gaussian Smoothing');
            testCase.App.FilterParam1EditField.Value = -2;
            testCase.press(testCase.App.filtrerButton);
            s1 = testCase.App.getAppStateSnapshot();
            testCase.verifyNotEmpty(s1.LastError);
            testCase.verifyEmpty(s1.ProcessedImage);

            % Invalid unstable deltaT for Anisotropic Diffusion
            testCase.choose(testCase.App.LesfiltresDropDown, 'Anisotropic Diffusion');
            testCase.App.FilterParam2EditField.Value = 0.50;
            testCase.press(testCase.App.filtrerButton);
            s2 = testCase.App.getAppStateSnapshot();
            testCase.verifyNotEmpty(s2.LastError);

            % Invalid out-of-range sensitivity for Adaptive Thresholding
            testCase.choose(testCase.App.lestransformationsDropDown, 'Adaptive Thresholding (Binary)');
            testCase.App.TransformParam2EditField.Value = 1.8;
            testCase.press(testCase.App.egaliserButton);
            s3 = testCase.App.getAppStateSnapshot();
            testCase.verifyNotEmpty(s3.LastError);
        end

        function testConstantImageAndResetOnImageSwitch(testCase)
            constImg = 0.5 * ones(64, 64);
            testCase.App.loadImageData(constImg, 'Constant_64');
            sConst = testCase.App.getAppStateSnapshot();
            testCase.verifyTrue(isfield(sConst.NoiseAnalysis, 'Uniforme'));

            testCase.choose(testCase.App.LesfiltresDropDown, 'Anisotropic Diffusion');
            testCase.press(testCase.App.filtrerButton);
            sFilt = testCase.App.getAppStateSnapshot();
            testCase.verifyEqual(sFilt.ProcessedImage, constImg, 'AbsTol', 1e-12);
            testCase.verifyTrue(isnan(sFilt.QualityMetrics.Filter.Brisque));

            testCase.choose(testCase.App.lestransformationsDropDown, 'Adaptive Thresholding (Binary)');
            testCase.press(testCase.App.egaliserButton);
            sTrans = testCase.App.getAppStateSnapshot();
            testCase.verifyEqual(sTrans.TransformedImage, false(64, 64));

            % Loading a new image must clear downstream processed & transformed state
            testCase.App.loadImageData(testCase.Phantom.saltPepper, 'Switched_SP');
            sSwitched = testCase.App.getAppStateSnapshot();
            testCase.verifyEmpty(sSwitched.ProcessedImage);
            testCase.verifyEmpty(sSwitched.TransformedImage);
            testCase.verifyTrue(isfield(sSwitched.NoiseAnalysis, 'SaltAndPepper'));

            % Reset button clears everything cleanly
            testCase.press(testCase.App.ResetButton);
            sReset = testCase.App.getAppStateSnapshot();
            testCase.verifyEmpty(sReset.OriginalImage);
            testCase.verifyEmpty(sReset.ProcessedImage);
            testCase.verifyEmpty(sReset.TransformedImage);
        end
    end
end

function deleteIfValid(h)
    if ~isempty(h) && isvalid(h)
        delete(h);
    end
end
