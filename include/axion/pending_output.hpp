#pragma once

#include <filesystem>
#include <stdexcept>
#include <string>
#include <unistd.h>

namespace axion {

// Stage an output on the destination filesystem so readers see a complete file.
class PendingOutput {
    std::filesystem::path destination_;
    std::string staging_;

public:
    explicit PendingOutput(const std::filesystem::path &destination) : destination_(destination) {
        auto ext = destination.extension().string();
        staging_ = (destination.parent_path() / (".axion-XXXXXX" + ext)).string();
        int fd = mkstemps(staging_.data(), int(ext.size()));
        if (fd < 0) throw std::runtime_error("cannot create output beside " + destination.string());
        ::close(fd);
    }
    PendingOutput(const PendingOutput &) = delete;
    PendingOutput &operator=(const PendingOutput &) = delete;
    ~PendingOutput() { if (!staging_.empty()) ::unlink(staging_.c_str()); }
    const std::string &path() const { return staging_; }
    void commit() {
        std::filesystem::rename(staging_, destination_);
        staging_.clear();
    }
};

} // namespace axion
