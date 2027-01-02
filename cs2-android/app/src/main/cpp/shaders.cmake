# Компилирует GLSL в SPIR-V и кладёт в заголовки: scene.vert -> scene_vert.h с массивом kSceneVert.
function(add_shaders target glslc srcdir)
  set(out ${CMAKE_CURRENT_BINARY_DIR}/shaders)
  file(MAKE_DIRECTORY ${out})
  foreach(stage vert frag)
    string(SUBSTRING ${stage} 0 1 first)
    string(TOUPPER ${first} first)
    string(SUBSTRING ${stage} 1 -1 rest)
    set(h ${out}/scene_${stage}.h)
    add_custom_command(OUTPUT ${h}
      COMMAND ${glslc} -O -mfmt=num ${srcdir}/scene.${stage} -o ${h}.num
      COMMAND ${CMAKE_COMMAND} -DIN=${h}.num -DOUT=${h} -DNAME=kScene${first}${rest} -P ${CMAKE_CURRENT_FUNCTION_LIST_DIR}/embed.cmake
      DEPENDS ${srcdir}/scene.${stage} ${CMAKE_CURRENT_FUNCTION_LIST_DIR}/embed.cmake VERBATIM)
    target_sources(${target} PRIVATE ${h})
  endforeach()
  target_include_directories(${target} PRIVATE ${out})
endfunction()
