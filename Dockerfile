# syntax=docker/dockerfile:1

FROM archlinux:base-devel

# create/add pacbrew user
RUN useradd -m "pacbrew" && \
  echo "pacbrew:pacbrew" | chpasswd && \
  echo "pacbrew ALL=(ALL) NOPASSWD: ALL" >> "/etc/sudoers.d/10-pacbrew" && \
  mkdir -p "/home/pacbrew/.ssh" && \
  chown -R pacbrew:pacbrew "/home/pacbrew/.ssh"

# add pacbrew repo to pacman config
RUN echo "[pacbrew]" >> /etc/pacman.conf && \
  echo "SigLevel = Optional TrustAll" >> /etc/pacman.conf && \
  echo "Server = https://pacman.mydedibox.fr/pacbrew/packages/" >> /etc/pacman.conf && \
  sed -i "s/PKGEXT=.*/PKGEXT='.pkg.tar.xz'/g" /etc/makepkg.conf # we want "tar.xz" packages for pacbrew

# install needed packages (ps4 and dreamcast toolchains, portlibs) and cleanup
# - dreamcast cdi images: cdrtools (mkisofs, used as genisoimage), cdi4dc (built below)
# - dreamcast kos utils (kmgenc, vqenc...) runtime libs: libpng libjpeg-turbo
RUN pacman-key --init && pacman-key --populate archlinux && \
  pacman -Syu --noconfirm && \
  pacman -S --noconfirm --needed \
    sudo openssh wget curl git cmake ninja nasm python dotnet-sdk zip unzip cdrtools libpng libjpeg-turbo \
    ps4-openorbis ps4-openorbis-portlibs \
    dc-toolchain dc-portlibs && \
  ln -sf /usr/bin/mkisofs /usr/local/bin/genisoimage && \
  pacman -Scc --noconfirm && \
  rm -rf /var/cache/pacman/pkg

# cdi4dc (dreamcast cdi images), from img4dc
# recent gcc: realpath needs _GNU_SOURCE (implicit declaration is an error)
# cmake 4: img4dc requires an old cmake version (policy minimum)
RUN git clone --depth 1 https://github.com/Kazade/img4dc.git /tmp/img4dc && \
  cmake -S /tmp/img4dc -B /tmp/img4dc/build -DCMAKE_C_FLAGS="-D_GNU_SOURCE" -DCMAKE_POLICY_VERSION_MINIMUM=3.5 && \
  cmake --build /tmp/img4dc/build -j"$(nproc)" && \
  install -m 755 /tmp/img4dc/build/cdi4dc/cdi4dc /tmp/img4dc/build/mds4dc/mds4dc /usr/local/bin/ && \
  rm -rf /tmp/img4dc
