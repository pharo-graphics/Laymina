"
I am the layout studio: I list the layouts a user can choose, show the description of the selected one and a table of its parameters with an editor for each, and draw a sample of the layout, small, medium or large, in a separate Bloc window. Each change of a parameter draws the sample again and tells how long the drawing took and what it measures (`LmLayoutMetrics>>summary`: crossings, bends, edge length, area), so the effect and the cost of a parameter can be seen at once. I am built entirely on the class-side `parametersOn:`, `layoutName` and `description` of the layout classes.

## Examples

```
LmLayoutStudioPresenter exampleDefault.
LmLayoutStudioPresenter exampleGrid
```

## Design Rationale

- **Generic.** I know no layout: a layout class appears in my list when it answers a `layoutName` (`LmLayout class>>namedLayoutClasses`), and its editors come from its `parametersOn:`, described to an `LmParameterFormBuilder`. A new layout or a new parameter shows up without changing me.
- **Parameters in a tree table.** Each row is an editor: its label in the first column, its input in the second. A layout parameter is a row whose children are the editors of the parameters of that layout (`LmParameterPresenter>>nestedEditors`), all expanded, so layouts made of layouts (`LmComponentsLayout`) are tuned at any depth in little room.
- **The rows are rebuilt only when they change**, that is when a nested layout gets another class. A plain value change keeps the table, so an input keeps the focus while a user types in it.
- **Each layout brings its samples.** The layout class answers a graph of each size (`LmLayout class>>sampleSmall`, `sampleMedium`, `sampleLarge`), chosen to show it off and laid out with an instance tuned for it. I edit that instance, and draw the graph through `LmBlocGraphBuilder class>>on:`, a new builder at each drawing since a builder is built once.
- **Spec for the form, a `BlSpace` for the drawing.** My widgets are plain Spec presenters, and the graph is drawn as a live Bloc element in a `BlSpace` of its own. So I work with any Spec backend, and Laymina-Spec2 needs no bridge between Spec and Bloc. The drawing is scaled down to fit the space, never enlarged.
- **A new sample per choice.** Choosing a layout class or a size takes a new sample, and edits its layout with the parameters the sample came with; the previous edits are dropped.

## Usage

1. Users open me with `LmLayoutStudioPresenter new open` or from the Tools entry of the world menu (`LmLayoutStudioPresenter class>>menuCommandOn:`).
2. Opening my window shows the preview space; closing it closes the space.
3. `selectLayoutClass:` and `selectSampleSize:` do from code what the lists do; `sampleGraph`, `editedLayout`, `editors`, `parametersTable`, `previewElement` and `drawingTimeText` answer what I show.
4. I keep the edited layout as long as I am open; nothing else refers to it.

## Implementation Notes

- Drawing builds the whole graph again (elements, measures, layout run): a few milliseconds on the small samples, one to three seconds on the larger ones. The time shown covers building and laying out the element, not computing the sample graph itself.
- `elementOf:` sends `forceLayout` to the element while it is still detached, so that it is laid out before it enters the space, where `forceLayout` is not allowed.
- `BlSpace>>show` is asynchronous: the space is open only once its host processed the request.
- `shownEditors` holds the editors of the rows on show, depth first; `parametersChanged` compares it with `allEditors` to know whether the rows changed.
"
Class {
	#name : 'LmLayoutStudioPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'layoutList',
		'descriptionText',
		'editors',
		'editedLayout',
		'previewSpace',
		'previewElement',
		'drawingTimeLabel',
		'parametersTable',
		'shownEditors',
		'sampleGraph',
		'sizeList'
	],
	#category : 'Laymina-Spec2-Studio',
	#package : 'Laymina-Spec2',
	#tag : 'Studio'
}

{ #category : 'examples' }
LmLayoutStudioPresenter class >> exampleDefault [
	"Open the studio on a tree layout: choose a layout on the left, change its parameters and watch the preview."

	<example>
	^ self instanceDefault open
]

{ #category : 'examples' }
LmLayoutStudioPresenter class >> exampleGrid [
	"Open the studio on a grid layout, whose alignments can be tried on nodes of different sizes."

	<example>
	^ self instanceGrid open
]

{ #category : 'instances' }
LmLayoutStudioPresenter class >> instanceDefault [
	"A studio editing a tree layout on ten collection classes."

	<sampleInstance>
	^ self new
]

{ #category : 'instances' }
LmLayoutStudioPresenter class >> instanceGrid [
	"A studio editing a grid layout on its small sample, boxes of different heights where alignments show."

	<sampleInstance>
	^ self new
		  selectLayoutClass: LmGridLayout;
		  yourself
]

{ #category : 'world menu' }
LmLayoutStudioPresenter class >> menuCommandOn: aBuilder [
	"Add the layout studio to the Tools menu of the world."

	<worldMenu>
	(aBuilder item: #LayminaLayoutStudio)
		parent: #Tools;
		order: 779;
		label: 'Laymina layout studio';
		iconName: #hierarchy;
		help: 'Try the Laymina layouts and their parameters on sample graphs.';
		action: [ self new open ]
]

{ #category : 'private' }
LmLayoutStudioPresenter >> addEditors: aCollection to: aStream [

	aCollection do: [ :each |
		aStream nextPut: each.
		self addEditors: each nestedEditors to: aStream ]
]

{ #category : 'private' }
LmLayoutStudioPresenter >> allEditors [
	"Answer my editors and, depth first, the editors nested in them."

	^ Array streamContents: [ :stream | self addEditors: editors to: stream ]
]

{ #category : 'layout' }
LmLayoutStudioPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 6;
		  add: layoutList height: 220;
		  add: descriptionText height: 110;
		  add: (SpBoxLayout newLeftToRight
			   spacing: 8;
			   add: sizeList width: 120;
			   add: drawingTimeLabel;
			   yourself)
		  expand: false;
		  add: parametersTable;
		  yourself
]

{ #category : 'private' }
LmLayoutStudioPresenter >> drawPreview [
	"Lay out the sample with the edited layout, show it in the preview space, and tell how long it took and what the drawing measures."

	| builder milliseconds |
	builder := LmBlocGraphBuilder on: sampleGraph.
	milliseconds := Time millisecondsToRun: [ previewElement := self elementOf: builder ].
	previewSpace root
		removeChildren;
		addChild: (self fittingElementOn: previewElement).
	drawingTimeLabel label: ('Drawn in {1} ms; {2}' format: {
		 milliseconds.
		 builder result metrics summary })
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> drawingTimeText [
	"Answer the text telling how long the last drawing took."

	^ drawingTimeLabel label
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> editedLayout [

	^ editedLayout
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> editors [

	^ editors
]

{ #category : 'private' }
LmLayoutStudioPresenter >> elementOf: aBuilder [
	"Answer the graph element of aBuilder, built and laid out."

	| element |
	element := aBuilder build.
	element forceLayout.
	^ element
]

{ #category : 'private' }
LmLayoutStudioPresenter >> fittingElementOn: anElement [
	"Answer an element showing anElement scaled down to fit the preview space, never enlarged."

	^ BlScalableElement new
		  constraintsDo: [ :c |
			  c horizontal matchParent.
			  c vertical matchParent ];
		  maxScale: 1;
		  contentElement: anElement;
		  yourself
]

{ #category : 'initialization' }
LmLayoutStudioPresenter >> initializePresenters [

	editors := #(  ).
	sizeList := self newDropList.
	sizeList
		items: #( #sampleSmall #sampleMedium #sampleLarge );
		display: [ :each | each allButFirst: 'sample' size ].
	layoutList := self newList.
	layoutList
		items: LmLayout namedLayoutClasses asArray;
		display: [ :each | each layoutName ].
	descriptionText := self newText.
	descriptionText beNotEditable.
	parametersTable := self newParametersTable.
	drawingTimeLabel := self newLabel.
	previewSpace := self newPreviewSpace.
	layoutList whenSelectedItemChangedDo: [ :each | self layoutClassChosen: each ].
	sizeList whenSelectedItemChangedDo: [ :each | self showSample ].
	self selectLayoutClass: LmTreeLayout
]

{ #category : 'initialization' }
LmLayoutStudioPresenter >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: 'Laymina layout studio';
		initialExtent: 450 @ 850;
		whenOpenedDo: [ previewSpace show ];
		whenClosedDo: [ previewSpace isOpened ifTrue: [ previewSpace close ] ]
]

{ #category : 'private' }
LmLayoutStudioPresenter >> layoutClassChosen: aClass [
	"A user chose aClass: show its description and its sample of the chosen size."

	descriptionText text: aClass description.
	self showSample
]

{ #category : 'private' }
LmLayoutStudioPresenter >> newParametersTable [
	"Answer a tree table with one row per parameter editor: its label, then its input. The row of a layout parameter holds the rows of the parameters of that layout."

	^ self newTreeColumnView
		  addColumn:
			  ((SpColumnViewColumn newTitle: 'Parameter' setup: [ :aPresenter | aPresenter newLabel ] bind: [ :aLabel :anEditor |
				    aLabel
					    label: anEditor parameter label;
					    help: anEditor parameter help ])
				   width: 170;
				   yourself);
		  addColumn: (SpColumnViewColumn newTitle: 'Value' setup: [ :aPresenter | aPresenter newPresenter ] bind: [ :aCell :anEditor |
			   aCell layout: (SpBoxLayout newLeftToRight
				    add: anEditor input;
				    yourself) ]);
		  children: [ :anEditor | anEditor nestedEditors ];
		  yourself
]

{ #category : 'private' }
LmLayoutStudioPresenter >> newPreviewSpace [
	"Answer the Bloc space where the sample is drawn; it opens and closes with my window."

	| space |
	space := BlSpace new.
	space
		title: 'Laymina layout preview';
		extent: 1000 @ 800.
	space root background: Color white.
	^ space
]

{ #category : 'private' }
LmLayoutStudioPresenter >> parametersChanged [
	"A parameter changed. When it was the class of a nested layout, the rows under it changed too: show the rows again. Otherwise the rows stay, so that an input keeps the focus while a user types in it. Then draw the sample."

	self allEditors = shownEditors ifFalse: [ self showParametersTable ].
	self drawPreview
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> parametersTable [

	^ parametersTable
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> previewElement [
	"Answer the graph element of the last drawing."

	^ previewElement
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> previewSpace [

	^ previewSpace
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> sampleGraph [
	"Answer the graph drawn, a sample of the chosen layout class, whose layout I edit."

	^ sampleGraph
]

{ #category : 'api - selecting' }
LmLayoutStudioPresenter >> selectLayoutClass: aClass [
	"Edit the layout of the sample of aClass, of the chosen size."

	layoutList selectItem: aClass
]

{ #category : 'api - selecting' }
LmLayoutStudioPresenter >> selectSampleSize: aSelector [
	"Show the sample answered by aSelector, #sampleSmall, #sampleMedium or #sampleLarge, of the chosen layout class."

	sizeList selectItem: aSelector
]

{ #category : 'private' }
LmLayoutStudioPresenter >> showEditors [
	"Show one editor per parameter of the edited layout, as its class describes them to an LmParameterFormBuilder, nested layouts expanded; each change draws the preview again."

	| builder |
	builder := LmParameterFormBuilder new.
	editedLayout class parametersOn: builder.
	editors := builder editorsOn: editedLayout instantiatedBy: [ :each | self instantiate: each ].
	editors do: [ :each | each whenValueChangedDo: [ :value | self parametersChanged ] ].
	self showParametersTable
]

{ #category : 'private' }
LmLayoutStudioPresenter >> showParametersTable [

	shownEditors := self allEditors.
	parametersTable roots: editors.
	parametersTable expandAll
]

{ #category : 'private' }
LmLayoutStudioPresenter >> showSample [
	"Take the sample of the chosen layout class and size, edit its layout and draw it."

	sampleGraph := layoutList selectedItem perform: sizeList selectedItem.
	editedLayout := sampleGraph layout.
	self showEditors.
	self drawPreview
]
