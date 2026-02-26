%% ============================================================================
%  AUTOMATED AM PERFORMANCE ANALYSIS SCRIPT
%  Model: AM_trial4.slx
%  Date: February 21, 2026
%% ============================================================================

%% SECTION 1: INITIALIZATION
clear all;
close all;
clc;

fprintf('========================================\n');
fprintf('AM MODULATION PERFORMANCE ANALYSIS\n');
fprintf('Model: AM_trial4\n');
fprintf('========================================\n\n');
%% SECTION 2: CONFIGURATION
cd('C:\Users\ben\Desktop\Signal_Test');
fprintf('Working directory: %s\n\n', pwd);

% SNR test values (in dB)
SNR_values = [0, 5, 10, 15, 20, 25, 30];

% Model name
model_name = 'AM_trial4';

% System parameters
fm = 100;            % Message frequency: 100 Hz
fc = 2000;           % Carrier frequency: 2000 Hz
fs = 1e6;            % Sampling frequency: 1 MHz
mu = 0.5;            % Modulation index: 0.5
sim_time = 0.01;     % Simulation time: 10 milliseconds

%% SECTION 3: PREPARE DATA STORAGE
num_tests = length(SNR_values);

% Initialize results structure
results = struct();
results.SNR_dB = zeros(num_tests, 1);
results.Input_Power = zeros(num_tests, 1);
results.Output_Power = zeros(num_tests, 1);
results.MSE = zeros(num_tests, 1);
results.Output_SNR_dB = zeros(num_tests, 1);
results.Power_Efficiency = zeros(num_tests, 1);
results.Bandwidth_Hz = zeros(num_tests, 1);

%% SECTION 4: LOAD MODEL
fprintf('Loading Simulink model...\n');

if ~bdIsLoaded(model_name)
    load_system(model_name);
end

% Fix AWGN simulation mode
try
    set_param([model_name '/AWGN Channel'], 'SimulateUsing', 'Interpreted execution');
    fprintf('AWGN Channel set to interpreted execution.\n');
catch
    fprintf('Could not set AWGN simulation mode.\n');
end

fprintf('Model loaded successfully.\n\n');

%% SECTION 5: RUN SIMULATIONS
fprintf('Running simulations...\n\n');

for i = 1:num_tests
    
    current_SNR = SNR_values(i);
    
    fprintf('Test %d/%d: SNR = %d dB... ', i, num_tests, current_SNR);
    
    try
        % Set SNR in AWGN Channel block
        set_param([model_name '/AWGN Channel'], 'SNR', num2str(current_SNR));
        
        % Run simulation
        out = sim(model_name, 'StopTime', num2str(sim_time));
        
        % Extract data from simulation output object
        % Your variables are: out.message_signal and out.demodulated_signal
        message_raw = out.message_signal;
        demodulated_raw = out.demodulated_signal;
        
        % Handle timeseries or numeric arrays
        if isa(message_raw, 'timeseries')
            message = message_raw.Data(:);
            demodulated = demodulated_raw.Data(:);
        elseif isnumeric(message_raw)
            message = message_raw(:);
            demodulated = demodulated_raw(:);
        else
            % Try to extract from structure
            message = double(message_raw(:));
            demodulated = double(demodulated_raw(:));
        end
        
        % Ensure same length
        min_len = min(length(message), length(demodulated));
        message = message(1:min_len);
        demodulated = demodulated(1:min_len);
        
        % Calculate performance metrics (no correction needed if demod is good)
        input_power = mean(message.^2);
        output_power = mean(demodulated.^2);
        mse_value = mean((message - demodulated).^2);
        
        % Output SNR
        if mse_value > 0
            output_snr = 10*log10(output_power / mse_value);
        else
            output_snr = Inf;
        end
        
        % Power efficiency
        if input_power > 0
            power_eff = (output_power / input_power) * 100;
        else
            power_eff = 0;
        end
        
        % Bandwidth (theoretical for AM = 2 × fm)
        bandwidth = 2 * fm;  % 2 × 100 Hz = 200 Hz
        
        % Store results
        results.SNR_dB(i) = current_SNR;
        results.Input_Power(i) = input_power;
        results.Output_Power(i) = output_power;
        results.MSE(i) = mse_value;
        results.Output_SNR_dB(i) = output_snr;
        results.Power_Efficiency(i) = power_eff;
        results.Bandwidth_Hz(i) = bandwidth;
        
        fprintf('Done!\n');
        
    catch ME
        fprintf('ERROR: %s\n', ME.message);
        
        % Store NaN for failed test
        results.SNR_dB(i) = current_SNR;
        results.Input_Power(i) = NaN;
        results.Output_Power(i) = NaN;
        results.MSE(i) = NaN;
        results.Output_SNR_dB(i) = NaN;
        results.Power_Efficiency(i) = NaN;
        results.Bandwidth_Hz(i) = NaN;
    end
    
end

%% SECTION 6: CREATE RESULTS TABLE
fprintf('\n========================================\n');
fprintf('RESULTS\n');
fprintf('========================================\n\n');

results_table = table(...
    results.SNR_dB, ...
    results.Input_Power, ...
    results.Output_Power, ...
    results.MSE, ...
    results.Output_SNR_dB, ...
    results.Power_Efficiency, ...
    results.Bandwidth_Hz, ...
    'VariableNames', {...
        'SNR_in_dB', ...
        'Input_Power_W', ...
        'Output_Power_W', ...
        'MSE', ...
        'Output_SNR_dB', ...
        'Power_Efficiency_Percent', ...
        'Bandwidth_Hz'});

% Display table
disp(results_table);

%% SECTION 7: SAVE TO EXCEL
filename = 'AM_trial4_Performance_Results.xlsx';
writetable(results_table, filename);
fprintf('\nResults saved to: %s\n', filename);

%% SECTION 8: GENERATE GRAPHS
fprintf('\nGenerating plots...\n');

figure('Position', [100, 100, 1200, 800]);

% Plot 1: Output SNR vs Input SNR
subplot(2, 3, 1);
plot(results.SNR_dB, results.Output_SNR_dB, '-o', ...
     'LineWidth', 2, 'MarkerSize', 8, 'Color', [0 0.4470 0.7410]);
grid on;
xlabel('Input SNR (dB)', 'FontSize', 11);
ylabel('Output SNR (dB)', 'FontSize', 11);
title('AM: Output SNR vs Input SNR', 'FontSize', 12, 'FontWeight', 'bold');

% Plot 2: MSE vs SNR (logarithmic scale)
subplot(2, 3, 2);
semilogy(results.SNR_dB, results.MSE, '-s', ...
         'LineWidth', 2, 'MarkerSize', 8, 'Color', [0.8500 0.3250 0.0980]);
grid on;
xlabel('Input SNR (dB)', 'FontSize', 11);
ylabel('Mean Squared Error', 'FontSize', 11);
title('AM: MSE vs Input SNR', 'FontSize', 12, 'FontWeight', 'bold');

% Plot 3: Power Efficiency vs SNR
subplot(2, 3, 3);
plot(results.SNR_dB, results.Power_Efficiency, '-^', ...
     'LineWidth', 2, 'MarkerSize', 8, 'Color', [0.9290 0.6940 0.1250]);
grid on;
xlabel('Input SNR (dB)', 'FontSize', 11);
ylabel('Power Efficiency (%)', 'FontSize', 11);
title('AM: Power Efficiency vs SNR', 'FontSize', 12, 'FontWeight', 'bold');
ylim([0 110]);

% Plot 4: Input vs Output Power
subplot(2, 3, 4);
plot(results.SNR_dB, results.Input_Power, '-o', ...
     'LineWidth', 2, 'MarkerSize', 8, 'DisplayName', 'Input Power');
hold on;
plot(results.SNR_dB, results.Output_Power, '-s', ...
     'LineWidth', 2, 'MarkerSize', 8, 'DisplayName', 'Output Power');
hold off;
grid on;
xlabel('SNR (dB)', 'FontSize', 11);
ylabel('Power (W)', 'FontSize', 11);
title('AM: Input vs Output Power', 'FontSize', 12, 'FontWeight', 'bold');
legend('Location', 'best');

% Plot 5: Bandwidth Occupancy
subplot(2, 3, 5);
bar(results.SNR_dB, results.Bandwidth_Hz);
grid on;
xlabel('SNR (dB)', 'FontSize', 11);
ylabel('Bandwidth (Hz)', 'FontSize', 11);
title('AM: Bandwidth Occupancy', 'FontSize', 12, 'FontWeight', 'bold');

% Plot 6: Overall Signal Quality
subplot(2, 3, 6);
signal_quality = 10*log10(1./results.MSE);
plot(results.SNR_dB, signal_quality, '-d', ...
     'LineWidth', 2, 'MarkerSize', 8, 'Color', [0.4940 0.1840 0.5560]);
grid on;
xlabel('Input SNR (dB)', 'FontSize', 11);
ylabel('Signal Quality (dB)', 'FontSize', 11);
title('AM: Overall Signal Quality', 'FontSize', 12, 'FontWeight', 'bold');

% Save plots
saveas(gcf, 'AM_trial4_Performance_Plots.png');
saveas(gcf, 'AM_trial4_Performance_Plots.fig');
fprintf('Plots saved!\n');

%% SECTION 9: SUMMARY STATISTICS
fprintf('\n========================================\n');
fprintf('SUMMARY STATISTICS\n');
fprintf('========================================\n');

fprintf('System Parameters:\n');
fprintf('  Message frequency: %d Hz\n', fm);
fprintf('  Carrier frequency: %d Hz\n', fc);
fprintf('  Bandwidth: %d Hz\n', 2*fm);
fprintf('\n');

fprintf('Average Bandwidth: %.2f Hz\n', mean(results.Bandwidth_Hz));

[max_eff, max_idx] = max(results.Power_Efficiency);
fprintf('Best Power Efficiency: %.2f%% at SNR = %d dB\n', ...
        max_eff, results.SNR_dB(max_idx));

[min_mse, min_idx] = min(results.MSE);
fprintf('Lowest MSE: %.6f at SNR = %d dB\n', ...
        min_mse, results.SNR_dB(min_idx));

[max_snr, max_snr_idx] = max(results.Output_SNR_dB);
fprintf('Highest Output SNR: %.2f dB at Input SNR = %d dB\n', ...
        max_snr, results.SNR_dB(max_snr_idx));

%% SECTION 10: SAVE WORKSPACE
save('AM_trial4_results.mat', 'results', 'results_table');
fprintf('\nWorkspace saved to AM_trial4_results.mat\n');

%% SECTION 11: COMPLETION
fprintf('\n========================================\n');
fprintf('ANALYSIS COMPLETE!\n');
fprintf('========================================\n');
fprintf('Files created:\n');
fprintf('  1. AM_trial4_Performance_Results.xlsx (data table)\n');
fprintf('  2. AM_trial4_Performance_Plots.png (graphs)\n');
fprintf('  3. AM_trial4_Performance_Plots.fig (editable graphs)\n');
fprintf('  4. AM_trial4_results.mat (MATLAB data)\n');
fprintf('\nYou can now use these files in your report!\n');
fprintf('========================================\n');

%% END OF SCRIPT