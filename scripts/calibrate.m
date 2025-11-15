%% ====== Step 1: Load image ======
imageFile = '/home/iits-lab/calibration6'; % Add extension if missing
I = imread(imageFile);
figure; imshow(I);
title('Calibration Image');

%% ====== Step 2: Detect checkerboard points ======
[imagePoints, boardSize] = detectCheckerboardPoints(I);
hold on; plot(imagePoints(:,1), imagePoints(:,2), 'ro'); hold off;
fprintf("Detected %d points on a %dx%d board.\n", ...
    size(imagePoints,1), boardSize(1), boardSize(2));

if isempty(imagePoints)
    error('No checkerboard points detected! Check lighting, glare, or pattern.');
end

%% ====== Step 3: Define real-world floor coordinates ======
squareSize = 0.10; % meters per square
worldPoints = generateCheckerboardPoints(boardSize, squareSize);

% Ensure same number of points
if size(worldPoints,1) ~= size(imagePoints,1)
    warning('Mismatched number of world and image points. Truncating to min length.');
    N = min(size(worldPoints,1), size(imagePoints,1));
    worldPoints = worldPoints(1:N,:);
    imagePoints = imagePoints(1:N,:);
end

%% ====== Step 4: Clean invalid or duplicate data ======
valid = all(~isnan(imagePoints), 2) & all(~isnan(worldPoints), 2);
imagePoints = imagePoints(valid,:);
worldPoints = worldPoints(valid,:);

[imagePoints, ia] = unique(imagePoints, 'rows', 'stable');
worldPoints = worldPoints(ia,:);

fprintf("Using %d valid unique points for calibration.\n", size(imagePoints,1));

%% ====== Step 5: Normalize image coordinates (for numerical stability) ======
x_img = imagePoints(:,1);
y_img = imagePoints(:,2);
x_mean = mean(x_img);
y_mean = mean(y_img);
x_scale = max(abs(x_img - x_mean));
y_scale = max(abs(y_img - y_mean));

x_n = (x_img - x_mean) / x_scale;
y_n = (y_img - y_mean) / y_scale;

%% ====== Step 6: Fit 5th-order polynomial mapping ======
maxOrder = 5;
[X, Y] = meshgrid(0:maxOrder, 0:maxOrder);
terms = X + Y <= maxOrder;
exponents = [X(terms), Y(terms)];

n = size(x_n,1);
A = zeros(n, size(exponents,1));
for k = 1:size(exponents,1)
    A(:,k) = (x_n.^exponents(k,1)) .* (y_n.^exponents(k,2));
end

% Check rank
rA = rank(A);
if rA < size(A,2)
    warning("Design matrix rank deficient! (rank=%d, cols=%d). Fit may be unstable.", rA, size(A,2));
end

% Solve least squares
coeff_x = A \ worldPoints(:,1);
coeff_y = A \ worldPoints(:,2);

if any(isnan(coeff_x)) || any(isnan(coeff_y))
    error('Polynomial fitting failed (NaN coefficients). Check data or normalization.');
end

fprintf("Computed %d polynomial coefficients for x and y.\n", length(coeff_x));

%% ====== Step 7: Denormalize (embed normalization info) ======
% Store normalization terms to apply later in projection
fprintf("\nNormalization parameters:\n");
fprintf("x_mean = %.6f, y_mean = %.6f, x_scale = %.6f, y_scale = %.6f\n", ...
    x_mean, y_mean, x_scale, y_scale);

%% ====== Step 8: Save coefficients for YAML ======
coeffs_x_str = sprintf('%.6e, ', coeff_x);
coeffs_y_str = sprintf('%.6e, ', coeff_y);

disp("projection_calibration_x:");
disp(['[ ', coeffs_x_str(1:end-2), ' ]']);
disp("projection_calibration_y:");
disp(['[ ', coeffs_y_str(1:end-2), ' ]']);

%% ====== Step 9: Diagnostic plots ======
% Compare fitted vs. measured world coordinates
pred_x = A * coeff_x;
pred_y = A * coeff_y;

figure;
subplot(1,2,1);
scatter(worldPoints(:,1), pred_x, 'filled');
xlabel('True X_{floor}'); ylabel('Fitted X_{floor}'); grid on; axis equal;
title('X Fit Validation');

subplot(1,2,2);
scatter(worldPoints(:,2), pred_y, 'filled');
xlabel('True Y_{floor}'); ylabel('Fitted Y_{floor}'); grid on; axis equal;
title('Y Fit Validation');
