import hls4ml
from pathlib import Path

import tensorflow as tf
from tensorflow.keras.layers import Input, Conv2D, MaxPooling2D, UpSampling2D, Concatenate, Activation, Multiply, BatchNormalization
from tensorflow.keras.models import Model

# --- Basic convolution block with BatchNorm ---
def conv_block(x, filters, kernel_size=3):
    x = Conv2D(filters, kernel_size, padding='same', use_bias=False)(x)
    x = BatchNormalization()(x)
    x = Activation('relu')(x)
    return x

# --- Attention mask block with BatchNorm ---
def mask_conv_block(x):
    in_channels = x.shape[-1]  # same number of channels for mask
    mask = Conv2D(in_channels, 1, padding='same', use_bias=False)(x)
    mask = BatchNormalization()(mask)
    mask = Activation('sigmoid')(mask)  # attention map in [0,1]
    
    # Apply attention: element-wise multiply
    out = Multiply()([x, mask])
    return out

# --- Build UNet++-like model ---
def build_unetpp_attention(input_shape=(128, 128, 3), base_filters=4):
    inputs = Input(shape=input_shape)

    # Encoder
    x00 = conv_block(inputs, base_filters)                     # 128x128x4
    x10 = conv_block(MaxPooling2D()(x00), base_filters * 2)    # 64x64x8

    # Decoder x01
    x10_up = UpSampling2D(size=(2, 2), interpolation='nearest')(x10)
    x10_masked = mask_conv_block(x10_up)                       # attention gating
    x01 = conv_block(Concatenate()([x00, x10_masked]), base_filters)

    # Decoder x02
    x01_down = MaxPooling2D()(x01)
    x02_input = Concatenate()([x01_down, x10])
    x02 = conv_block(x02_input, base_filters * 2)
    x02_up = UpSampling2D(size=(2, 2), interpolation='nearest')(x02)

    # Final stage
    x_final = Concatenate()([x01, x02_up])
    x_final = conv_block(x_final, base_filters)
    output = Conv2D(1, 1, activation='sigmoid', name='final_output')(x_final)

    return Model(inputs, output)


# --- Build and Load ---
model = build_unetpp_attention()
weight_path = r"C:\Users\Debjyoti\Desktop\hls4ml_final\cyto\cyto_hl4ml(no_optimizer).h5"
model.load_weights(weight_path)
print("✅ Weights loaded from:", weight_path)

# --- HLS4ML Configuration ---
config = hls4ml.utils.config_from_keras_model(
    model,
    granularity='name',
    default_precision='ap_fixed<16,6>',
    default_reuse_factor=1,
    backend='Vitis'
)

# Model-level config
config['Model']['Strategy'] = 'Resource'
config['Model']['PipelineStyle'] = 'frp'
config['Model']['ReuseFactor'] = 1

# Layer-level tuning
for layer_name in config['LayerName']:
    layer_cfg = config['LayerName'][layer_name]
    layer_cfg['ReuseFactor'] = 1
    layer_cfg['Trace'] = False  # Default off

    if layer_name == 'final_output':
        layer_cfg['Precision'] = 'ap_fixed<20,8>'  # Improve sigmoid accuracy
        layer_cfg['DataPrecision'] = 'ap_fixed<20,8>'
        layer_cfg['WeightsPrecision'] = 'ap_fixed<20,8>'
        layer_cfg['BiasPrecision'] = 'ap_fixed<20,8>'
        layer_cfg['Trace'] = True

    elif layer_name.startswith('conv2d_'):
        layer_cfg['Precision'] = 'ap_fixed<18,6>'
        layer_cfg['DataPrecision'] = 'ap_fixed<18,6>'
        layer_cfg['WeightsPrecision'] = 'ap_fixed<18,6>'
        layer_cfg['BiasPrecision'] = 'ap_fixed<18,6>'

    elif layer_name.startswith('activation_'):
        layer_cfg['Precision'] = 'ap_fixed<16,6>'

    elif 'pooling' in layer_name or 'up_sampling' in layer_name:
        layer_cfg['Precision'] = 'ap_fixed<16,6>'
        layer_cfg['Trace'] = True  # Optional: enable for debug

    elif 'concatenate' in layer_name:
        layer_cfg['Precision'] = 'ap_fixed<18,6>'
        layer_cfg['Trace'] = True  # Important for debugging mismatches

    else:
        layer_cfg['Precision'] = 'ap_fixed<16,6>'

# --- Convert and Build HLS Model ---
output_dir = r"C:\Users\Debjyoti\Desktop\hls4ml_final\cyto\vitis_project"

hls_model = hls4ml.converters.convert_from_keras_model(
    model,
    hls_config=config,
    output_dir=output_dir,
    part='xcku085-flva1517-2-e',
    backend='Vitis',
    io_type='io_stream',
    clock_period=5
)

hls_model.build(
    csim=False,
    synth=True,
    cosim=False,
    validation=False,
    export=False,
    vsynth=False
)

print("✅ HLS build complete at:", output_dir)
