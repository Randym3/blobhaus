"""Makes Resources/Meaning.model, the small language model that finds memories by meaning.

It is BGE small (English, version 1.5) by the Beijing Academy of Artificial Intelligence, under the MIT license.
Weights are rounded to 8 bits, which makes the file four times smaller. Needs Python with onnx and numpy.

    python3 Tools/make_meaning_model.py

File layout, read by SentenceModel.swift. Numbers are little endian:
    "BLOBMEAN"
    UInt32 length of the vocabulary, then the vocabulary, one word piece per line
    zeros up to a multiple of 4
    the weights, in the order of `weights` below. A matrix is one Float32 scale per row, then its Int8 numbers.
    A list is Float32 numbers.
"""

import hashlib
import io
import json
import pathlib
import urllib.request
import zipfile

import numpy
import onnx
from onnx import numpy_helper

VERSION = "1.25.0-beta35"
NAME = "langchain4j-embeddings-bge-small-en-v15"
SOURCE = f"https://repo1.maven.org/maven2/dev/langchain4j/{NAME}/{VERSION}/{NAME}-{VERSION}.jar"
CHECKSUM = "3795010bc8f461cf574694b711375bb937982e0a9d0d6bad1e9649fff2abbd12"
LAYERS = 12


def download():
    jar = urllib.request.urlopen(SOURCE).read()
    found = hashlib.sha256(jar).hexdigest()
    if found != CHECKSUM:
        raise SystemExit(f"The download isn't the expected file: {found}")
    return zipfile.ZipFile(io.BytesIO(jar))


def weights(model):
    """Matrices and lists in the order in which the model uses them."""
    tensors = {tensor.name: numpy_helper.to_array(tensor) for tensor in model.graph.initializer}
    # The export lost the names of the big matrices, but not their order: six for each layer.
    unnamed = iter([tensor for name, tensor in tensors.items() if name.startswith("onnx::MatMul")])

    yield tensors["embeddings.word_embeddings.weight"]
    yield tensors["embeddings.position_embeddings.weight"]
    yield tensors["embeddings.token_type_embeddings.weight"][0]
    yield tensors["embeddings.LayerNorm.weight"]
    yield tensors["embeddings.LayerNorm.bias"]
    for number in range(LAYERS):
        layer = f"encoder.layer.{number}."
        for part in ["attention.self.query", "attention.self.key", "attention.self.value", "attention.output.dense"]:
            yield next(unnamed)
            yield tensors[f"{layer}{part}.bias"]
        yield tensors[f"{layer}attention.output.LayerNorm.weight"]
        yield tensors[f"{layer}attention.output.LayerNorm.bias"]
        for part in ["intermediate.dense", "output.dense"]:
            yield next(unnamed)
            yield tensors[f"{layer}{part}.bias"]
        yield tensors[f"{layer}output.LayerNorm.weight"]
        yield tensors[f"{layer}output.LayerNorm.bias"]


def packed(tensor):
    if tensor.ndim == 1:
        return tensor.astype("<f4").tobytes()
    scales = numpy.abs(tensor).max(axis=1, keepdims=True) / 127
    scales[scales == 0] = 1
    return scales.astype("<f4").tobytes() + numpy.round(tensor / scales).astype("i1").tobytes()


def main():
    files = download()
    vocabulary = json.loads(files.read("bge-small-en-v1.5-tokenizer.json"))["model"]["vocab"]
    words = "\n".join(sorted(vocabulary, key=vocabulary.get)).encode()
    head = b"BLOBMEAN" + len(words).to_bytes(4, "little") + words
    head += bytes(-len(head) % 4)
    model = onnx.load_model_from_string(files.read("bge-small-en-v1.5.onnx"))
    target = pathlib.Path(__file__).parent.parent / "Resources" / "Meaning.model"
    target.write_bytes(head + b"".join(packed(tensor) for tensor in weights(model)))
    print(f"Wrote {target}, {target.stat().st_size / 1e6:.0f} MB")


main()
