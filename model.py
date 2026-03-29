import os
import numpy as np
from PIL import Image
import tensorflow as tf
from tensorflow.keras.layers import (
    Input, Conv2D, MaxPooling2D, UpSampling2D, Concatenate,
    Activation, Multiply, BatchNormalization
)
from tensorflow.keras.models import Model
from tensorflow.keras.callbacks import ModelCheckpoint
from tensorflow.keras.optimizers import Adam
from sklearn.model_selection import train_test_split
import matplotlib.pyplot as plt


# ================================
# Model Components
# ================================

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
    out = Multiply()([x, mask])  # apply attention
    return out

# --- Build UNet++ with attention ---
def build_unetpp_attention(input_shape=(128, 128, 3), base_filters=4):
    inputs = Input(shape=input_shape)

    # Encoder
    x00 = conv_block(inputs, base_filters)  # 128x128
    x10 = conv_block(MaxPooling2D()(x00), base_filters * 2)  # 64x64

    # Decoder x01
    x10_up = UpSampling2D(size=(2, 2), interpolation='nearest')(x10)
    x10_masked = mask_conv_block(x10_up)  # attention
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