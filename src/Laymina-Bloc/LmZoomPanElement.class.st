"
I show a content element, usually the element of a graph built by `LmBlocGraphBuilder`, that the user can zoom and pan: the mouse wheel or a two-finger move on a trackpad scrolls (shift: sideways), with command or control held it zooms around the pointer, dragging pans, a double click shows the whole content again, and two buttons floating at my top right corner, + and -, zoom in and out around my center.

```
   +--------------------------------+
   |                          [ + ] |  zoomInButton: zoom by buttonStep
   |        content                 |
   |     (scaled, moved)      [ - ] |  zoomOutButton: zoom by 1 / buttonStep
   |                                |
   +--------------------------------+
   the buttons stay in place when the content is zoomed or panned
``` At first, and until the user moves it, I fit the content: reduced to fit in me if needed, never enlarged, and centered.

## Examples

```
LmZoomPanElement instanceOnClassBoxes
```

## Design Rationale

- **A transformation, not a relayout.** Zooming and panning only change the transformation of the content (`scale`, then `offset`, around its top-left corner): the graph is neither laid out nor drawn again, so it stays fast on large graphs and keeps its elements, their hover handlers included.
- **Fitted until the user moves it.** While `isFitted`, I fit the content again whenever it or I change size (a relayout, a resized window); once the user zooms or pans, I keep the view chosen. `fit` (a double click) goes back to fitting.
- **Zoom around the pointer.** The content point under the pointer stays under it, as in map viewers; one wheel notch with command or control zooms by `wheelStep`, without them it scrolls by `scrollStep` pixels (`wheelWith:`, as in drawing tools: a plain wheel is a scroll), between `minimumScale` and `maximumScale`.
- **Pan from anywhere.** A drag pans whether it starts on the background or on a node: the nodes of a graph view are not dragged.
- **Floating buttons, for users without a wheel.** They are my children, in front of the content (a new content goes in at index 1), and outside its transformation, so they never move with it; `placeButtons` keeps them at the top right corner when I am resized. They eat the drags and double clicks on them, so that pressing them neither pans nor fits.
- **Why not `BlScalableElement`.** It scales its content to its own size with a strategy, but offers no pan nor zoom around a point.

## Usage

1. `LmLayoutStudioPresenter>>fittingElementOn:` creates me for each drawing of the studio preview and gives me the graph element with `contentElement:`; the `SpBlocPresenter` of the studio shows me.
2. I react to the mouse wheel, drag and double-click events and to clicks on my buttons by myself; code can also send `zoomBy:around:`, `panBy:`, `panTo:` and `fit`.
3. A new `contentElement:` replaces the previous content and fits the new one.

## Implementation Notes

- I listen to the extent changes of my content with one handler (`contentExtentHandler`), removed from a content I no longer show.
- Event positions are converted with `globalPointToLocal:`, so I work wherever I am in the scene.

## Invariants and Assumptions

- My content is my first child, at 0 @ 0 before its transformation, followed by the two buttons; I use `BlBasicLayout` and clip it.
- `scale` stays between `minimumScale` and `maximumScale` when the user zooms; `fit` never makes it larger than 1.
"
Class {
	#name : 'LmZoomPanElement',
	#superclass : 'BlElement',
	#instVars : [
		'contentElement',
		'scale',
		'offset',
		'isFitted',
		'dragStart',
		'contentExtentHandler',
		'zoomInButton',
		'zoomOutButton'
	],
	#category : 'Laymina-Bloc',
	#package : 'Laymina-Bloc'
}

{ #category : 'instances' }
LmZoomPanElement class >> instanceOnClassBoxes [
	"A zoom pan element, 600 @ 400 on white, showing the classes of Laymina drawn by a flow."

	<sampleInstance>
	^ self new
		  extent: 600 @ 400;
		  background: Color white;
		  contentElement: LmBlocGraphBuilder instanceCells build;
		  yourself
]

{ #category : 'private' }
LmZoomPanElement >> applyTransformation [

	contentElement ifNotNil: [ :content |
		content transformDo: [ :builder |
			builder
				topLeftOrigin;
				scaleBy: scale;
				translateBy: offset ].
		self showVisibleContent ]
]

{ #category : 'private' }
LmZoomPanElement >> buttonSize [

	^ 28
]

{ #category : 'private' }
LmZoomPanElement >> buttonStep [
	"Answer the zoom factor of one click on the + button."

	^ 1.25
]

{ #category : 'accessing' }
LmZoomPanElement >> contentElement [

	^ contentElement
]

{ #category : 'accessing' }
LmZoomPanElement >> contentElement: anElement [
	"Show anElement, fitted, instead of my current content, behind the zoom buttons."

	contentElement ifNotNil: [ :previous |
		previous removeEventHandler: contentExtentHandler.
		self removeChild: previous ].
	contentElement := anElement.
	self addChild: anElement at: 1.
	anElement addEventHandler: contentExtentHandler.
	self fit
]

{ #category : 'event handling' }
LmZoomPanElement >> dragWith: aDragEvent [
	"Pan my content by the way the pointer went since the drag started."

	dragStart ifNil: [ ^ self ].
	aDragEvent consume.
	self panTo: dragStart value + ((self globalPointToLocal: aDragEvent position) - dragStart key)
]

{ #category : 'event handling' }
LmZoomPanElement >> endDrag [
	"Forget the drag that just ended."

	dragStart := nil
]

{ #category : 'zooming' }
LmZoomPanElement >> fit [
	"Show the whole content, reduced to fit in me if needed but never enlarged, and centered. I keep fitting it as it or I change size, until the user zooms or pans."

	| contentExtent |
	isFitted := true.
	contentElement ifNil: [ ^ self ].
	contentExtent := contentElement extent.
	(contentExtent x > 0 and: [ contentExtent y > 0 ]) ifFalse: [ ^ self ].
	scale := (self extent x / contentExtent x min: self extent y / contentExtent y) min: 1.
	offset := self extent - (contentExtent * scale) / 2.
	self applyTransformation
]

{ #category : 'initialization' }
LmZoomPanElement >> initialize [

	super initialize.
	scale := 1.
	offset := 0 @ 0.
	isFitted := true.
	self
		layout: BlBasicLayout new;
		clipChildren: true.
	zoomInButton := self newButton: '+' zoomingBy: self buttonStep.
	zoomOutButton := self newButton: '-' zoomingBy: 1 / self buttonStep.
	self addChild: zoomInButton.
	self addChild: zoomOutButton.
	self initializeEventHandlers
]

{ #category : 'initialization' }
LmZoomPanElement >> initializeEventHandlers [

	contentExtentHandler := BlEventHandler
		                        on: BlElementExtentChangedEvent
		                        do: [ :event | self refit ].
	self addEventHandlerOn: BlElementExtentChangedEvent do: [ :event |
		self placeButtons.
		self refit ].
	self addEventHandlerOn: BlMouseWheelEvent do: [ :event | self wheelWith: event ].
	self addEventHandlerOn: BlDragStartEvent do: [ :event | self startDragWith: event ].
	self addEventHandlerOn: BlDragEvent do: [ :event | self dragWith: event ].
	self addEventHandlerOn: BlDragEndEvent do: [ :event | self endDrag ].
	self addEventHandlerOn: BlDoubleClickEvent do: [ :event | self fit ]
]

{ #category : 'accessing' }
LmZoomPanElement >> isFitted [
	"Answer whether I show my content as fit does, the user having not zoomed nor panned since."

	^ isFitted
]

{ #category : 'private' }
LmZoomPanElement >> maximumScale [

	^ 50
]

{ #category : 'private' }
LmZoomPanElement >> minimumScale [

	^ 1 / 50
]

{ #category : 'private' }
LmZoomPanElement >> newButton: aString zoomingBy: aFactor [
	"Answer a round button showing aString, floating over my content, that zooms by aFactor around my center when clicked. It eats the drags and double clicks on it, so that they do not pan nor fit the content."

	| button label |
	label := BlTextElement new text: (aString asRopedText
		          fontSize: 16;
		          yourself).
	label constraintsDo: [ :c |
		c frame horizontal alignCenter.
		c frame vertical alignCenter ].
	button := BlElement new
		          layout: BlFrameLayout new;
		          extent: self buttonSize asPoint;
		          geometry: (BlRoundedRectangleGeometry cornerRadius: 6);
		          background: (Color white alpha: 0.9);
		          border: (BlBorder paint: Color gray width: 1);
		          addChild: label;
		          yourself.
	button addEventHandlerOn: BlClickEvent do: [ :event |
		event consume.
		self zoomBy: aFactor around: self extent / 2 ].
	button addEventHandlerOn: BlDragStartEvent do: [ :event | event consume ].
	button addEventHandlerOn: BlDoubleClickEvent do: [ :event | event consume ].
	^ button
]

{ #category : 'accessing' }
LmZoomPanElement >> offset [
	"Answer where the top-left corner of my content is drawn, in my coordinates."

	^ offset
]

{ #category : 'zooming' }
LmZoomPanElement >> panBy: aPoint [
	"Move my content by aPoint, in my coordinates."

	self panTo: offset + aPoint
]

{ #category : 'zooming' }
LmZoomPanElement >> panTo: aPoint [
	"Draw the top-left corner of my content at aPoint, in my coordinates."

	offset := aPoint.
	isFitted := false.
	self applyTransformation
]

{ #category : 'private' }
LmZoomPanElement >> placeButtons [
	"Keep the zoom buttons at my top right corner, the + above the -."

	| margin left |
	margin := 10.
	left := self extent x - self buttonSize - margin.
	zoomInButton position: left @ margin.
	zoomOutButton position: left @ (margin + self buttonSize + 4)
]

{ #category : 'private' }
LmZoomPanElement >> refit [
	"Fit my content again after a change of size, unless the user moved it."

	isFitted ifTrue: [ self fit ]
]

{ #category : 'accessing' }
LmZoomPanElement >> scale [
	"Answer how much my content is enlarged (above 1) or reduced (below 1)."

	^ scale
]

{ #category : 'accessing' }
LmZoomPanElement >> scrollStep [
	"Answer how many pixels one notch of the wheel scrolls my content."

	^ 20
]

{ #category : 'private' }
LmZoomPanElement >> showVisibleContent [
	"Let a graph content (LmGraphElement) draw only the nodes and edges in my visible area; all of them while I fit it, since it is then shown whole."

	(contentElement respondsTo: #showOnlyIn:) ifFalse: [ ^ self ].
	isFitted
		ifTrue: [ contentElement showAll ]
		ifFalse: [ contentElement showOnlyIn: self visibleArea ]
]

{ #category : 'event handling' }
LmZoomPanElement >> startDragWith: aDragStartEvent [
	"Remember where the drag started and where my content was, so that the drag pans it."

	aDragStartEvent consume.
	dragStart := (self globalPointToLocal: aDragStartEvent position) -> offset
]

{ #category : 'accessing' }
LmZoomPanElement >> visibleArea [
	"Answer the part of my content I show, in the coordinates of my content."

	^ 0 @ 0 - offset / scale extent: self extent / scale
]

{ #category : 'private' }
LmZoomPanElement >> wheelStep [
	"Answer the zoom factor of one notch of the mouse wheel. Small, since a two-finger move on a trackpad sends many notches."

	^ 1.03
]

{ #category : 'event handling' }
LmZoomPanElement >> wheelWith: aWheelEvent [
	"Scroll my content with the wheel or a two-finger move on a trackpad, both ways (shift turns a vertical wheel into a horizontal scroll); zoom around the pointer instead when the primary modifier (command on macOS, control elsewhere) or control is held, as a trackpad pinch does."

	| modifiers vector |
	modifiers := aWheelEvent modifiers.
	(modifiers isPrimaryModifier or: [ modifiers isCtrl ]) ifTrue: [ ^ self zoomWith: aWheelEvent ].
	aWheelEvent consume.
	vector := aWheelEvent vector.
	(modifiers isShift and: [ vector x isZero ]) ifTrue: [ vector := vector y @ 0 ].
	self panBy: vector * self scrollStep
]

{ #category : 'zooming' }
LmZoomPanElement >> zoomBy: aFactor around: aPoint [
	"Enlarge my content by aFactor (reduce it below 1), keeping the content point at aPoint, in my coordinates, where it is."

	| newScale |
	newScale := ((scale * aFactor) max: self minimumScale) min: self maximumScale.
	offset := aPoint - ((aPoint - offset) * (newScale / scale)).
	scale := newScale.
	isFitted := false.
	self applyTransformation
]

{ #category : 'accessing' }
LmZoomPanElement >> zoomInButton [

	^ zoomInButton
]

{ #category : 'accessing' }
LmZoomPanElement >> zoomOutButton [

	^ zoomOutButton
]

{ #category : 'event handling' }
LmZoomPanElement >> zoomWith: aWheelEvent [
	"Zoom in when the wheel goes up, out when it goes down, around the pointer."

	aWheelEvent consume.
	self
		zoomBy: (self wheelStep raisedTo: ((aWheelEvent vector y max: -3) min: 3))
		around: (self globalPointToLocal: aWheelEvent position)
]
