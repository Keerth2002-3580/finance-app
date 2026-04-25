from PIL import Image

def remove_white_bg(img_path, out_path):
    try:
        img = Image.open(img_path).convert("RGBA")
        datas = img.getdata()

        newData = []
        for item in datas:
            # Change all white (also very light shades of white/grey) to transparent
            if item[0] > 230 and item[1] > 230 and item[2] > 230:
                newData.append((255, 255, 255, 0))
            else:
                newData.append(item)

        img.putdata(newData)
        img.save(out_path, "PNG")
        print("Successfully removed background and saved to " + out_path)
    except Exception as e:
        print("Error: " + str(e))

if __name__ == "__main__":
    remove_white_bg("assets/images/logo.png", "assets/images/logo_transparent.png")
