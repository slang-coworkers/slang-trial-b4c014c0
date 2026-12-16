// Regression test for shader-slang/slang#13376: adding a matrix-layout coercion for arrays
// (see matrix-layout-array-coercion.slang) must not accept arrays whose shapes genuinely
// differ. Only the layout operand may differ; an element matrix of another shape, or another
// element count, stays a type error.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -target hlsl -profile cs_6_0 -entry main

[shader("compute")]
[numthreads(1, 1, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    row_major float4x4 rows[3];
    float4x4 plain[3];

    // Element count differs.
    float4x4 wrongCount[2] = rows;
    //CHECK: error
    //CHECK: expected an expression of type 'matrix<float,4,4>[2]', got 'matrix<float,4,4>[3]'

    // Element matrix shape differs.
    float3x4 wrongShape[3] = rows;
    //CHECK: error
    //CHECK: expected an expression of type 'matrix<float,3,4>[3]', got 'matrix<float,4,4>[3]'

    // Element scalar type differs.
    row_major int4x4 wrongScalar[3] = rows;
    //CHECK: error
    //CHECK: expected an expression of type 'matrix<int,4,4>[3]', got 'matrix<float,4,4>[3]'
}
