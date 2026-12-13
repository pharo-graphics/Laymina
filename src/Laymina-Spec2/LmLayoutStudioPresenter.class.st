"
I am the layout studio: I list the layouts a user can choose, with a search field under the list to narrow it, show the description of the selected one and a table of what can be tuned, with an editor for each: the settings of the whole graph (edge routing, padding, edge weight and minimum length), the parameters of the layout and, in a nested sample, the layout and padding of each box. I draw a sample of the layout, chosen among those of its class (`LmLayout class>>samples`), beside them in my window, past a splitter. Checkboxes turn on and off the highlight of the node under the mouse and the arrowheads, and a button lays the drawing out again. Each change of a parameter draws the sample again and tells how long the drawing took and what it measures (`LmLayoutMetrics>>summary`: crossings, bends, edge length, area), so the effect and the cost of a parameter can be seen at once. I am built entirely on the class-side `parametersOn:`, `layoutName` and `description` of the layout classes.

## Examples

```
LmLayoutStudioPresenter exampleDefault.
LmLayoutStudioPresenter exampleGrid
```

## Design Rationale

- **Generic.** I know no layout: a layout class appears in my list when it answers a `layoutName` (`LmLayout class>>namedLayoutClasses`), and its editors come from its `parametersOn:`, described to an `LmParameterFormBuilder`. A new layout or a new parameter shows up without changing me.
- **Parameters in a tree table.** Each row is an editor: its label in the first column, its input in the second. A layout parameter is a row whose children are the editors of the parameters of that layout (`LmParameterPresenter>>nestedEditors`), all expanded, so layouts made of layouts (`LmComponentsLayout`) are tuned at any depth in little room. The top rows are groups (`LmParameterGroupPresenter`): Graph, editing an `LmGraphSettings` of the sample; the layout of the top level, named after its class; then one row per box of the sample, editing its layout, which may be Inherited (`LmInheritedLayout`), and its padding.
- **The rows are rebuilt only when they change**, that is when a nested layout gets another class. A plain value change keeps the table, so an input keeps the focus while a user types in it.
- **Each layout brings its samples.** The layout class answers its samples (`LmLayout class>>samples`), each a graph written as literals with the parameters it illustrates (`LmLayoutSample`); I list them by name and show the description of the chosen one under that of the layout. I edit the layout of its graph, and draw the graph through `LmBlocGraphBuilder class>>on:`, a new builder at each drawing since a builder is built once.
- **Spec for the form, Bloc for the drawing.** My widgets are plain Spec presenters, and the graph is a live Bloc element shown by an `SpBlocPresenter`, which embeds it on any Spec backend (Morphic, Toplo). So Laymina-Spec2 needs no bridge of its own between Spec and Bloc. The drawing is scaled down to fit, never enlarged, and stays interactive: hovering a node highlights it (`LmBlocGraphBuilder>>highlight:`).
- **Laying out again keeps the elements.** The button sends `relayout` to the builder of the drawing instead of drawing again: only the layout runs, so a layout that depends on chance (`LmForceLayout`) shows another result, and the time shown is that of the layout alone. The checkboxes change how the elements are built, so they draw again.
- **A new sample per choice.** Choosing a layout class or a sample takes a new sample, and edits its layout with the parameters the sample came with; the previous edits are dropped, unless Keep settings is checked and the new layout is of the same class.

## Usage

1. Users open me with `LmLayoutStudioPresenter new open` or from the Tools entry of the world menu (`LmLayoutStudioPresenter class>>menuCommandOn:`).
2. The drawing lives in my window; the `SpBlocPresenter` closes its Bloc space when the window closes.
3. `selectLayoutClass:` and `selectSampleNamed:` do from code what the lists do; `sampleGraph`, `editedLayout`, `editors`, `parametersTable`, `previewElement`, `previewBuilder`, `previewPresenter` and `drawingTimeText` answer what I show.
4. I keep the edited layout as long as I am open; nothing else refers to it.

## Implementation Notes

- Drawing builds the whole graph again (elements, measures, layout run): a few milliseconds on the small samples, one to three seconds on the larger ones. The time shown covers building and laying out the element, not computing the sample graph itself.
- `elementOf:` sends `forceLayout` to the element while it is still detached, so that it is laid out before it enters the space of the preview, where `forceLayout` is not allowed.
- I keep the chosen layout class (`layoutClass`) rather than reading the selection of the list: a search may hide the chosen class from the list while a user changes the sample.
- `rows` holds the roots of the parameters table; `editors` only the editors of the parameters of the edited layout.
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
		'previewElement',
		'drawingTimeLabel',
		'parametersTable',
		'shownEditors',
		'sampleGraph',
		'previewPresenter',
		'previewBuilder',
		'highlightCheckBox',
		'arrowheadsCheckBox',
		'relayoutButton',
		'layoutListLabel',
		'layoutClass',
		'rows',
		'sampleList',
		'keepSettingsCheckBox',
		'addNodeButton',
		'removeNodeButton',
		'addedNodeCount',
		'animateCheckBox',
		'pinButton',
		'pinnedPresenter',
		'pinnedResult',
		'pinnedName',
		'comparisonLabel',
		'pinnedSampleName',
		'previewBox',
		'floatingLabelsCheckBox'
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

{ #category : 'accessing' }
LmLayoutStudioPresenter >> addNodeButton [

	^ addNodeButton
]

{ #category : 'private' }
LmLayoutStudioPresenter >> allEditors [
	"Answer the rows of my parameters table and, depth first, the editors nested in them."

	^ Array streamContents: [ :stream | self addEditors: rows to: stream ]
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> arrowheadsCheckBox [

	^ arrowheadsCheckBox
]

{ #category : 'private' }
LmLayoutStudioPresenter >> boxEditorsOn: aNode [
	"Answer the editors of the layout and the padding of aNode, a box."

	| builder |
	builder := LmParameterFormBuilder new.
	(builder layout: #layout)
		label: 'Layout';
		beInheritable;
		help: 'The layout placing the nodes of this box; Inherited takes the layout of the box or graph holding it.'.
	(builder number: #padding)
		label: 'Padding';
		default: 10;
		minimum: 0;
		help: 'Room left between the border of this box and the nodes it holds.'.
	^ builder editorsOn: aNode instantiatedBy: [ :each | self instantiate: each ]
]

{ #category : 'private' }
LmLayoutStudioPresenter >> changeAddedNodeCountBy: anInteger [
	"Add or remove nodes to the sample (never fewer than none added) and draw it laid out from the drawing on show; tell how far the nodes kept moved."

	| previous milliseconds |
	addedNodeCount + anInteger < 0 ifTrue: [ ^ self ].
	addedNodeCount := addedNodeCount + anInteger.
	previous := previewBuilder result.
	sampleGraph := self sampleGraphWithAddedNodes.
	previewBuilder := (LmBlocGraphBuilder on: sampleGraph)
		                  highlightsOnHover: highlightCheckBox state;
		                  floatingLabels: self floatingLabels;
		                  arrowheads: arrowheadsCheckBox state;
		                  draggableNodes: true;
		                  collapsible: true;
		                  previousResult: previous;
		                  transitionDuration: self transitionDuration;
		                  yourself.
	milliseconds := Time millisecondsToRun: [ previewElement := self elementOf: previewBuilder ].
	previewPresenter blocElement: (self fittingElementOn: previewElement).
	self showTime: milliseconds taken: 'Laid out from the drawing before'.
	drawingTimeLabel label: ('{1}; kept nodes moved {2} on average, {3} pairs swapped' format: {
		 drawingTimeLabel label.
		 ((previewBuilder result displacementFrom: previous) roundTo: 0.1).
		 (previewBuilder result orderChangesFrom: previous) })
]

{ #category : 'comparing' }
LmLayoutStudioPresenter >> comparison [
	"Answer the comparison of the pinned drawing with the live one, nil when no drawing is pinned."

	(pinnedResult isNil or: [ previewBuilder isNil ]) ifTrue: [ ^ nil ].
	^ LmResultComparison of: pinnedResult and: previewBuilder result
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> comparisonLabel [

	^ comparisonLabel
]

{ #category : 'comparing' }
LmLayoutStudioPresenter >> comparisonText [
	"Answer the line comparing the pinned drawing (left) with the live one (right), empty when no drawing is pinned."

	| comparison |
	comparison := self comparison ifNil: [ ^ '' ].
	^ String streamContents: [ :stream |
		  stream
			  nextPutAll: 'Pinned ';
			  nextPutAll: pinnedName;
			  nextPutAll: ' (left) vs ';
			  nextPutAll: self nameOfEditedLayout;
			  nextPutAll: ' (right): '.
		  comparison measures
			  do: [ :each |
				  stream
					  nextPutAll: (comparison nameOf: each);
					  space;
					  print: (comparison firstValueOf: each) rounded;
					  nextPutAll: ' / ';
					  print: (comparison secondValueOf: each) rounded;
					  nextPutAll: (#( '' ' <' ' >' ) at: (#( #tie #first #second ) indexOf: (comparison winnerOf: each))) ]
			  separatedBy: [ stream nextPutAll: ', ' ] ]
]

{ #category : 'layout' }
LmLayoutStudioPresenter >> defaultLayout [
	"The sample choice has a row of its own, with the choice to keep the settings on its right; the metrics of the drawing take the full width below it. A pinned drawing is shown on the left of the live one, under a line comparing their measures."

	^ SpPanedLayout newLeftToRight
		  positionOfSlider: 450;
		  add: (SpBoxLayout newTopToBottom
			   spacing: 6;
			   add: layoutListLabel expand: false;
			   add: layoutList height: 250;
			   add: descriptionText height: 110;
			   add: (SpBoxLayout newLeftToRight
				    spacing: 8;
				    add: sampleList width: 260;
				    add: keepSettingsCheckBox;
				    yourself)
			   expand: false;
			   add: drawingTimeLabel expand: false;
			   add: (SpBoxLayout newLeftToRight
				    spacing: 8;
				    add: highlightCheckBox;
				    add: floatingLabelsCheckBox;
				    add: arrowheadsCheckBox;
				    add: animateCheckBox;
				    add: relayoutButton;
				    add: addNodeButton;
				    add: removeNodeButton;
				    add: pinButton;
				    yourself)
			   expand: false;
			   add: parametersTable;
			   yourself);
		  add: self previewLayout;
		  yourself
]

{ #category : 'private' }
LmLayoutStudioPresenter >> descriptionOf: aSample [
	"Answer the text describing the chosen layout class, then aSample."

	^ String streamContents: [ :stream |
		  stream
			  nextPutAll: layoutClass description;
			  cr;
			  cr;
			  nextPutAll: 'Sample: ';
			  nextPutAll: aSample description ]
]

{ #category : 'private' }
LmLayoutStudioPresenter >> drawPreview [
	"Lay out the sample with the edited layout in a new builder, show it with the interactions chosen, moving there from the drawing on show when animated, and tell how long it took and what the drawing measures."

	| milliseconds previous |
	previous := previewBuilder ifNotNil: [ previewBuilder result ].
	previewBuilder := (LmBlocGraphBuilder on: sampleGraph)
		                  highlightsOnHover: highlightCheckBox state;
		                  floatingLabels: self floatingLabels;
		                  arrowheads: arrowheadsCheckBox state;
		                  draggableNodes: true;
		                  collapsible: true;
		                  transitionDuration: self transitionDuration;
		                  yourself.
	milliseconds := Time millisecondsToRun: [ previewElement := self elementOf: previewBuilder ].
	(previous isNotNil and: [ self transitionDuration isNotNil ]) ifTrue: [
		previewBuilder animateFrom: previous duration: self transitionDuration ].
	previewPresenter blocElement: (self fittingElementOn: previewElement).
	self showTime: milliseconds taken: 'Drawn'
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

{ #category : 'layout' }
LmLayoutStudioPresenter >> fillPreviewBox [
	"Put the live drawing alone in the box of the drawings, or the comparison line above the pinned drawing and the live one side by side. Spec adds presenters, not layouts, to a box on show, so the two drawings go in a presenter of their own. Their Bloc elements are built again in new spaces, so they leave the old ones first."

	{
		previewPresenter.
		pinnedPresenter } do: [ :each | each blocElement ifNotNil: [ :element | element removeFromParent ] ].
	previewBox removeAll.
	pinnedResult ifNil: [ ^ previewBox add: previewPresenter ].
	previewBox
		add: comparisonLabel expand: false;
		add: (self newPresenter
			 layout: (SpPanedLayout newLeftToRight
				  add: pinnedPresenter;
				  add: previewPresenter;
				  yourself);
			 yourself)
]

{ #category : 'private' }
LmLayoutStudioPresenter >> fittingElementOn: anElement [
	"Answer an element showing anElement on white, scaled down to fit the preview, never enlarged; the user can then scroll with the mouse wheel or trackpad, zoom with command or control held, pan by dragging, and fit it again with a double click."

	^ LmZoomPanElement new
		  constraintsDo: [ :c |
			  c horizontal matchParent.
			  c vertical matchParent ];
		  background: Color white;
		  contentElement: anElement;
		  yourself
]

{ #category : 'private' }
LmLayoutStudioPresenter >> floatingLabels [
	"Answer how the preview floats the label of the node under the mouse, or nil when it does not."

	^ floatingLabelsCheckBox state
		  ifTrue: [ LmFloatingLabels new ]
		  ifFalse: [ nil ]
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> floatingLabelsCheckBox [

	^ floatingLabelsCheckBox
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> highlightCheckBox [

	^ highlightCheckBox
]

{ #category : 'initialization' }
LmLayoutStudioPresenter >> initializeChoices [

	sampleList := self newDropList.
	sampleList display: [ :each | each name ].
	keepSettingsCheckBox := self newCheckBox.
	keepSettingsCheckBox
		label: 'Keep settings';
		help:
			'Keep the parameters edited when choosing another sample of the same layout, instead of taking those the sample illustrates.';
		state: false.
	layoutListLabel := self newLabel.
	layoutListLabel label: 'Available layouts'.
	layoutList := self newFilteringList.
	layoutList
		items: LmLayout namedLayoutClasses asArray;
		display: [ :each | each layoutName ].
	descriptionText := self newText.
	descriptionText beNotEditable
]

{ #category : 'initialization' }
LmLayoutStudioPresenter >> initializeComparison [

	pinnedPresenter := self instantiate: SpBlocPresenter.
	comparisonLabel := self newLabel.
	pinButton := self newButton.
	pinButton
		label: 'Pin';
		help:
			'Keep the drawing on show on the left, to compare it with the drawings of other layouts or parameters on the same sample; press again to unpin.';
		action: [ self togglePinned ]
]

{ #category : 'initialization' }
LmLayoutStudioPresenter >> initializeDrawingOptions [

	highlightCheckBox := self newCheckBox.
	highlightCheckBox
		label: 'Highlight on hover';
		help: 'Dim what is not linked to the node under the mouse.';
		state: true.
	floatingLabelsCheckBox := self newCheckBox.
	floatingLabelsCheckBox
		label: 'Floating labels';
		help: 'Show the label of the node under the mouse in a bubble beside it, readable even when the node is too small for it.';
		state: true.
	arrowheadsCheckBox := self newCheckBox.
	arrowheadsCheckBox
		label: 'Arrowheads';
		state: true.
	animateCheckBox := self newCheckBox.
	animateCheckBox
		label: 'Animate';
		help: 'Move the nodes and edges from the drawing on show to the new one, instead of drawing the new one at once.';
		state: true.
	relayoutButton := self newButton.
	relayoutButton
		label: 'Lay out again';
		help: 'Run the layout again on the drawn elements; a layout that depends on chance draws another graph.';
		action: [ self relayoutPreview ].
	addedNodeCount := 0.
	addNodeButton := self newButton.
	addNodeButton
		label: 'Add a node';
		help:
			'Add a node joined to one of the sample, and lay the graph out from the drawing on show: the nodes kept stay close to where they were.';
		action: [ self changeAddedNodeCountBy: 1 ].
	removeNodeButton := self newButton.
	removeNodeButton
		label: 'Remove a node';
		help: 'Remove the node added last, and lay the graph out from the drawing on show.';
		action: [ self changeAddedNodeCountBy: -1 ]
]

{ #category : 'initialization' }
LmLayoutStudioPresenter >> initializePresenters [

	editors := #(  ).
	self initializeChoices.
	self initializeDrawingOptions.
	self initializeComparison.
	parametersTable := self newParametersTable.
	drawingTimeLabel := self newLabel.
	previewPresenter := self instantiate: SpBlocPresenter.
	layoutList whenSelectionChangedDo: [ :selection | selection selectedItem ifNotNil: [ :each | self layoutClassChosen: each ] ].
	sampleList whenSelectedItemChangedDo: [ :each | (each isNotNil and: [ layoutClass isNotNil ]) ifTrue: [ self showSample ] ].
	highlightCheckBox whenChangedDo: [ self drawPreview ].
	floatingLabelsCheckBox whenChangedDo: [ self drawPreview ].
	arrowheadsCheckBox whenChangedDo: [ self drawPreview ].
	self selectLayoutClass: LmTreeLayout
]

{ #category : 'initialization' }
LmLayoutStudioPresenter >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: 'Laymina layout studio';
		initialExtent: 1400 @ 850
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> keepSettingsCheckBox [

	^ keepSettingsCheckBox
]

{ #category : 'private' }
LmLayoutStudioPresenter >> layoutClassChosen: aClass [
	"A user chose aClass: list its samples and show the one of the same name as the sample shown, or its first one. I keep aClass, since searching may hide it from the list afterwards. While the list changes, layoutClass is nil so that the list does not draw each sample it selects."

	| shownName samples |
	shownName := sampleList selectedItem ifNotNil: [ :each | each name ].
	samples := aClass samples.
	layoutClass := nil.
	sampleList items: samples.
	sampleList selectItem: (samples detect: [ :each | each name = shownName ] ifNone: [ samples first ]).
	layoutClass := aClass.
	self showSample
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> layoutList [

	^ layoutList
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> layoutListLabel [

	^ layoutListLabel
]

{ #category : 'comparing' }
LmLayoutStudioPresenter >> nameOfEditedLayout [
	"Answer the name of the layout chosen in the list, without the Lm prefix (the sample may lay out its top level with another one)."

	^ (layoutClass ifNil: [ editedLayout class ]) name allButFirst: 2
]

{ #category : 'private' }
LmLayoutStudioPresenter >> newBoxRows [
	"Answer a row per box of the sample (a node holding nodes), editing its layout and its padding."

	^ sampleGraph nodes select: [ :each | each isLeaf not ] thenCollect: [ :each |
		  (self instantiate: LmParameterGroupPresenter)
			  setTitle: each model asString editors: (self boxEditorsOn: each);
			  help: 'A box of the graph, laying out the nodes it holds.';
			  yourself ]
]

{ #category : 'private' }
LmLayoutStudioPresenter >> newGraphRow [
	"Answer the row of the settings of the whole sample graph: edge routing, padding and the values of its edges."

	^ (self instantiate: LmParameterGroupPresenter)
		  setTitle: 'Graph' editors: (LmGraphSettings editorsOn: sampleGraph instantiatedBy: [ :each | self instantiate: each ]);
		  help: 'Settings of the whole graph, whatever its layout.';
		  yourself
]

{ #category : 'private' }
LmLayoutStudioPresenter >> newLayoutRow [
	"Answer the row of the edited layout, which places the top-level nodes, holding the editors of its parameters."

	^ (self instantiate: LmParameterGroupPresenter)
		  setTitle: 'Layout: ' , editedLayout class layoutName editors: editors;
		  help: 'The layout placing the top-level nodes of the graph.';
		  yourself
]

{ #category : 'private' }
LmLayoutStudioPresenter >> newParametersTable [
	"Answer a tree table with one row per editor: its label, then its input. The row of a layout parameter holds the rows of the parameters of that layout, and the row of a group the rows of its editors."

	^ self newTreeColumnView
		  addColumn:
			  ((SpColumnViewColumn newTitle: 'Parameter' setup: [ :aPresenter | aPresenter newLabel ] bind: [ :aLabel :anEditor |
				    aLabel
					    label: anEditor labelText;
					    help: anEditor helpText ])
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
LmLayoutStudioPresenter >> parametersChanged [
	"A parameter changed. When it was the class of a nested layout, the rows under it changed too: show the rows again. Otherwise the rows stay, so that an input keeps the focus while a user types in it. Then draw the sample."

	self allEditors = shownEditors ifFalse: [ self showParametersTable ].
	self drawPreview
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> parametersTable [

	^ parametersTable
]

{ #category : 'comparing' }
LmLayoutStudioPresenter >> pin [
	"Move the drawing on show to the left, as it is at the end of its transition, and keep its result, then draw the sample again on the right: from now on each drawing is compared with the pinned one."

	previewBuilder ifNil: [ ^ self ].
	previewBuilder finishTransition.
	pinnedResult := previewBuilder result.
	pinnedName := self nameOfEditedLayout.
	pinnedSampleName := sampleList selectedItem ifNotNil: [ :each | each name ].
	previewElement removeFromParent.
	pinnedPresenter blocElement: (self fittingElementOn: previewElement).
	pinButton label: 'Unpin'.
	self rebuildPreviewLayout.
	self drawPreview
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> pinButton [

	^ pinButton
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> pinnedResult [

	^ pinnedResult
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> previewBuilder [
	"Answer the builder of the last drawing."

	^ previewBuilder
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> previewElement [
	"Answer the graph element of the last drawing."

	^ previewElement
]

{ #category : 'layout' }
LmLayoutStudioPresenter >> previewLayout [
	"Answer the box of the drawings: the live drawing alone, or, once a drawing is pinned, the line comparing them above the pinned drawing and the live one side by side. Pinning changes the box only, not the rest of the window."

	previewBox := SpBoxLayout newTopToBottom.
	previewBox spacing: 6.
	self fillPreviewBox.
	^ previewBox
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> previewPresenter [

	^ previewPresenter
]

{ #category : 'comparing' }
LmLayoutStudioPresenter >> rebuildPreviewLayout [
	"Show or hide the pinned drawing. The Bloc presenters are built again in new spaces, so their elements leave the old ones first."

	previewBox ifNil: [ self layout: self defaultLayout ] ifNotNil: [ self fillPreviewBox ]
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> relayoutButton [

	^ relayoutButton
]

{ #category : 'private' }
LmLayoutStudioPresenter >> relayoutPreview [
	"Lay the elements on show out again from scratch, without building them anew, with another seed so that a layout depending on chance (force, stress, random) draws another graph; tell how long it took and what the drawing measures."

	| milliseconds |
	editedLayout reseed.
	previewBuilder
		previousResult: nil;
		transitionDuration: self transitionDuration.
	milliseconds := Time millisecondsToRun: [ previewBuilder relayout ].
	self showTime: milliseconds taken: 'Laid out again'
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> removeNodeButton [

	^ removeNodeButton
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> sampleGraph [
	"Answer the graph drawn, a sample of the chosen layout class, whose layout I edit."

	^ sampleGraph
]

{ #category : 'private' }
LmLayoutStudioPresenter >> sampleGraphWithAddedNodes [
	"Answer a new graph of the chosen sample, with my layout and router, and as many added nodes as asked, #new1, #new2…, each joined from a node of the sample picked in turn."

	| graph sources |
	graph := sampleList selectedItem graph.
	graph layout: editedLayout.
	graph router: sampleGraph router.
	sources := graph children copy.
	1 to: addedNodeCount do: [ :index |
		| model |
		model := ('new' , index printString) asSymbol.
		graph addNode: model extent: 50 @ 22.
		sources ifNotEmpty: [ graph addEdgeFromModel: (sources at: index * 7 \\ sources size + 1) model toModel: model ] ].
	^ graph
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> sampleList [

	^ sampleList
]

{ #category : 'api - selecting' }
LmLayoutStudioPresenter >> selectLayoutClass: aClass [
	"Edit the layout of the sample of aClass, of the chosen size."

	layoutList selectItem: aClass
]

{ #category : 'api - selecting' }
LmLayoutStudioPresenter >> selectSampleNamed: aString [
	"Show the sample of the chosen layout class named aString."

	sampleList selectItem: (sampleList items detect: [ :each | each name = aString ])
]

{ #category : 'private' }
LmLayoutStudioPresenter >> showEditors [
	"Show the rows of the parameters table: the settings of the whole graph, the layout of its top level with one editor per parameter, as its class describes them to an LmParameterFormBuilder, then a row per box of the sample. Each change draws the preview again."

	| builder |
	builder := LmParameterFormBuilder new.
	editedLayout class parametersOn: builder.
	editors := builder editorsOn: editedLayout instantiatedBy: [ :each | self instantiate: each ].
	rows := {
		        self newGraphRow.
		        self newLayoutRow } , self newBoxRows.
	rows do: [ :each | each whenValueChangedDo: [ :value | self parametersChanged ] ].
	self showParametersTable
]

{ #category : 'private' }
LmLayoutStudioPresenter >> showParametersTable [

	shownEditors := self allEditors.
	parametersTable roots: rows.
	parametersTable expandAll
]

{ #category : 'private' }
LmLayoutStudioPresenter >> showSample [
	"Build the graph of the chosen sample, edit its layout, or keep editing the layout shown when a user asked to keep the settings and it is of the same class, and draw it. Nodes added to the previous sample are dropped. A pinned drawing stays while the sample keeps its name (choosing another layout shows the sample of the same name), and is unpinned otherwise, since it draws another graph."

	| sample |
	sample := sampleList selectedItem.
	addedNodeCount := 0.
	sample name = pinnedSampleName ifFalse: [ self unpin ].
	sampleGraph := sample graph.
	(keepSettingsCheckBox state and: [ editedLayout class == sampleGraph layout class ])
		ifTrue: [ sampleGraph layout: editedLayout ]
		ifFalse: [ editedLayout := sampleGraph layout ].
	descriptionText text: (self descriptionOf: sample).
	self showEditors.
	self drawPreview
]

{ #category : 'private' }
LmLayoutStudioPresenter >> showTime: milliseconds taken: aString [

	drawingTimeLabel label: ('{1} in {2} ms; {3}' format: {
		 aString.
		 milliseconds.
		 previewBuilder result metrics summary }).
	comparisonLabel label: self comparisonText
]

{ #category : 'comparing' }
LmLayoutStudioPresenter >> togglePinned [

	pinnedResult ifNil: [ self pin ] ifNotNil: [ self unpin ]
]

{ #category : 'private' }
LmLayoutStudioPresenter >> transitionDuration [
	"Answer how long the drawing takes to move to a new layout: nil when not animated."

	^ animateCheckBox state
		  ifTrue: [ 400 milliSeconds ]
		  ifFalse: [ nil ]
]

{ #category : 'comparing' }
LmLayoutStudioPresenter >> unpin [

	pinnedResult ifNil: [ ^ self ].
	pinnedResult := nil.
	pinnedName := nil.
	pinnedSampleName := nil.
	pinnedPresenter blocElement: BlElement new.
	pinButton label: 'Pin'.
	comparisonLabel label: ''.
	self rebuildPreviewLayout
]
