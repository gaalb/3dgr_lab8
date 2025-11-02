#version 300 es
in vec4 vertexPosition;
in vec4 vertexTexCoord;
in vec4 vertexNormal;
// LABTODO: attributes for rigging/blending
in vec4 blendIndices;
in vec4 blendWeights;
out vec4 texCoord; // passed to FS
out vec4 worldPosition;
out vec4 worldNormal;

struct DualQuat {
  vec4 q;
  vec4 t;
};

uniform struct {
  sampler2D boneQTexture;
  sampler2D boneTTexture;
  /*iMSc: instance*/
  float nBones;
} multiMesh;

uniform struct{
  mat4 viewProjMatrix;
  vec3 position;
} camera;

DualQuat readDQ(float iBone){
  float u = (iBone + 0.5) / multiMesh.nBones;
  DualQuat d;
  d.q = texture(multiMesh.boneQTexture, vec2(u, 0.0));
  d.t = texture(multiMesh.boneTTexture, vec2(u, 0.0));
  return d;
}

void main(void) {
  // LABTODO: read all DQ data for smooth skinning
  vec4 idx = blendIndices;
  vec4 w   = blendWeights;
  w.w = 1.0-dot(w.xyz, vec3(1, 1, 1));
  DualQuat dq0 = readDQ(idx.x);
  DualQuat dq1 = readDQ(idx.y);
  DualQuat dq2 = readDQ(idx.z);
  DualQuat dq3 = readDQ(idx.w);

  // LABTODO: fix podality
  vec3 podality = vec3(
  (dot(dq0.q, dq1.q) >= 0.0) ? 1.0 : -1.0,
  (dot(dq0.q, dq2.q) >= 0.0) ? 1.0 : -1.0,
  (dot(dq0.q, dq3.q) >= 0.0) ? 1.0 : -1.0
  );
  w.yzw *= podality;
  // LABTODO: blending for smooth skinning
  vec4 q = w.x * dq0.q + w.y * dq1.q + w.z * dq2.q + w.w * dq3.q;
  vec4 t = w.x * dq0.t + w.y * dq1.t + w.z * dq2.t + w.w * dq3.t;

  // LABTODO: normalize dq
  float lenQ = length(q);
  if(lenQ > 0.0){
    q /= lenQ;
    t /= lenQ;
  }
  DualQuat dq;
  dq.q = q;
  dq.t = t;

  // rotate with dq
  vec3 blendedPos = vertexPosition.xyz + 2.0 * cross(dq.q.xyz,
            cross(dq.q.xyz, vertexPosition.xyz) +
            dq.q.w * vertexPosition.xyz);
  // translate by dq
  blendedPos += 2.0*(dq.q.w*dq.t.xyz - dq.t.w*dq.q.xyz + cross(dq.q.xyz, dq.t.xyz));
  // iMSc: offset by instance

  worldPosition = vec4(blendedPos, 1);
  gl_Position = worldPosition * camera.viewProjMatrix;
  texCoord = vertexTexCoord;
  // rotate by dq
  worldNormal.xyz = vertexNormal.xyz + 2.0 * cross(dq.q.xyz, cross(dq.q.xyz, vertexNormal.xyz) + dq.q.w * vertexNormal.xyz);
}
