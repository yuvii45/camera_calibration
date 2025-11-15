%% === Test projection with normalization ===
clear; clc; close all;

% ====== 1. Load image ======
imageFile = '/home/iits-lab/calibration6'; 
I = imread(imageFile);
imshow(I); hold on; title('Click points to test floor projection');

% ====== 2. Coefficients from calibration ======
calib_x = [ 2.823082e+00, 2.713259e+00, 2.130858e-01, 4.817678e-01, -1.170954e-02, -1.694040e-01, 2.058180e-02, -8.813974e-02, -3.337970e-02, 8.510944e-02, 1.946266e-02, 2.991918e-02, 2.550076e-01, -1.879839e-02, -1.846036e-01, 5.522125e-03, 4.376131e-02, 3.659827e-02, -2.169082e-02, -6.681682e-02, -8.687436e-03 ];
calib_y = [ 1.908566e+00, 7.066763e-02, 5.743217e-02, 7.374529e-03, -7.599560e-03, -1.378212e-03, -1.991770e+00, -1.477084e-01, -3.402764e-01, 8.707031e-03, 1.240502e-01, 1.075406e-01, 1.511804e-02, -9.141224e-02, -1.435246e-02, -1.736517e-01, 1.152089e-02, 1.317564e-01, -4.439983e-02, -1.063822e-02, 4.523364e-02 ];
x_mean = 847.066925;
y_mean = 1062.402213;
x_scale = 685.066925;
y_scale = 936.159690;

maxOrder = 5;
[X,Y] = meshgrid(0:maxOrder,0:maxOrder);
terms = X + Y <= maxOrder;
exponents = [X(terms), Y(terms)];

% ====== 3. Pick points ======
disp('Click a few points, press Enter when done.');
[x_img, y_img] = getpts;
plot(x_img, y_img, 'ro', 'MarkerSize', 8);

% ====== 4. Compute floor coordinates ======
nPts = numel(x_img);
x_floor = zeros(nPts,1);
y_floor = zeros(nPts,1);

for i = 1:nPts
    xn = (x_img(i) - x_mean)/x_scale;
    yn = (y_img(i) - y_mean)/y_scale;
    features = zeros(1,length(calib_x));
    for k = 1:size(exponents,1)
        features(k) = (xn^exponents(k,1)) * (yn^exponents(k,2));
    end
    x_floor(i) = sum(features .* calib_x);
    y_floor(i) = sum(features .* calib_y);
end

% ====== 5. Display results ======
disp('--- Projected Floor Coordinates ---');
disp(table(x_img, y_img, x_floor, y_floor));
