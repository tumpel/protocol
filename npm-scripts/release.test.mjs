import assert from "node:assert/strict";
import { test } from "node:test";
import { ImageReleaseSchema, ReleaseManifestSchema } from "../build/schemas/schemas.ts";

const a = "a".repeat(64);
const b = "b".repeat(64);
const c = "c".repeat(64);
const commit = "0".repeat(40);

test("an old current.json whose base names its OCI image and rootfs tar parses without them", () => {
  const release = ReleaseManifestSchema.parse({
    releaseVersion: "0.40.0",
    commit,
    channelProtocolVersion: 49,
    supervisors: [
      {
        architecture: "Amd64",
        sha256: a,
        sizeBytes: 1,
        supervisorVersion: "0.40.0",
        downloadUrl: "https://example.com/supervisor",
        guestProtocolVersion: 16,
      },
    ],
    clis: [
      { architecture: "Amd64", sha256: a, sizeBytes: 1, cliVersion: "0.40.0", downloadUrl: "https://example.com/cli" },
    ],
    images: [],
    harnessLayers: [
      { harness: "Shell", harnessVersion: "1", architecture: "Amd64", layerDigest: a, manifestDigest: b, sizeBytes: 1 },
    ],
    bases: [
      {
        architecture: "Amd64",
        imageDigest: a,
        kernelDigest: b,
        manifestDigest: c,
        ociDigest: a,
        rootfsDigest: b,
      },
    ],
  });
  assert.deepEqual(release.bases, [{ architecture: "Amd64", imageDigest: a, kernelDigest: b, manifestDigest: c }]);
});

test("an images.json with no full images parses", () => {
  const images = {
    imageReleaseVersion: "images-v1.2.3",
    commit,
    guestProtocolVersion: 16,
    images: [],
    baseLayoutVersion: 1,
    bases: [{ architecture: "Amd64", imageDigest: a, kernelDigest: b, manifestDigest: c }],
  };
  assert.deepEqual(ImageReleaseSchema.parse(images), images);
});
